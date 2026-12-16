{
  perSystem = {pkgs, ...}: let
    inherit (pkgs) writers;
  in {
    # Registers as "Claude Code (figma)" to bypass Figma's DCR client_name allowlist and writes Albedo's creds.json.
    packages.figma-mcp-oauth =
      writers.writePython3Bin "figma-mcp-oauth" {
        # Keep the script's long lines.
        flakeIgnore = ["E501"];
      } ''
        """Authenticate with Figma's MCP server via OAuth 2.1 PKCE and save tokens to Albedo.

        Figma's dynamic client registration allowlists known client_name values and
        rejects "albedo" with HTTP 403. Based on rexdotsh/figma-mcp-oauth-bypass, this
        registers as "Claude Code (figma)", runs the PKCE flow on localhost:9876, and
        writes the resulting credential directly into Albedo's creds.json.

        The daemon's settings lock is process-local, so this rewrites creds.json without
        it; avoid signing in while Albedo is talking to the Figma server.
        """

        from __future__ import annotations

        import argparse
        import base64
        import hashlib
        import http.server
        import json
        import os
        import secrets
        import sys
        import tempfile
        import time
        import urllib.error
        import urllib.parse
        import urllib.request
        import webbrowser
        from pathlib import Path

        SERVER_URL = "https://mcp.figma.com/mcp"
        RESOURCE_METADATA_URL = "https://mcp.figma.com/.well-known/oauth-protected-resource"
        ISSUER = "https://api.figma.com"
        REGISTER_URL = "https://api.figma.com/v1/oauth/mcp/register"
        AUTHORIZE_URL = "https://www.figma.com/oauth/mcp"
        TOKEN_URL = "https://api.figma.com/v1/oauth/token"
        SCOPE = "mcp:connect"
        USER_AGENT = "claude-cli/2.1.348 (external, cli)"
        CALLBACK_PORT = 9876
        REDIRECT_URI = f"http://localhost:{CALLBACK_PORT}/callback"


        def albedo_creds_path() -> Path:
            albedo_home = os.environ.get("ALBEDO_HOME")
            if albedo_home:
                return Path(albedo_home) / "creds.json"
            xdg_data = os.environ.get("XDG_DATA_HOME") or str(Path.home() / ".local" / "share")
            return Path(xdg_data) / "albedo" / "creds.json"


        def post_request(url: str, body: bytes, content_type: str) -> dict:
            req = urllib.request.Request(
                url,
                data=body,
                method="POST",
                headers={
                    "Content-Type": content_type,
                    "Accept": "application/json",
                    "User-Agent": USER_AGENT,
                },
            )
            try:
                with urllib.request.urlopen(req, timeout=30) as resp:
                    return json.loads(resp.read().decode("utf-8"))
            except urllib.error.HTTPError as err:
                detail = err.read().decode("utf-8", errors="replace")
                raise RuntimeError(f"POST {url} failed with HTTP {err.code}: {detail}") from err


        def register() -> tuple[str, str]:
            body = json.dumps(
                {
                    "client_name": "Claude Code (figma)",
                    "redirect_uris": [REDIRECT_URI],
                    "grant_types": ["authorization_code", "refresh_token"],
                    "response_types": ["code"],
                    "token_endpoint_auth_method": "none",
                }
            ).encode("utf-8")
            data = post_request(REGISTER_URL, body, "application/json")
            client_id = data.get("client_id")
            client_secret = data.get("client_secret")
            if not isinstance(client_id, str) or not client_id:
                raise RuntimeError("Registration response missing client_id")
            if not isinstance(client_secret, str) or not client_secret:
                raise RuntimeError("Registration response missing client_secret")
            return client_id, client_secret


        class _LoopbackHTTPServer(http.server.HTTPServer):
            allow_reuse_address = True


        def _first(params: dict[str, list[str]], key: str) -> str | None:
            values = params.get(key)
            return values[0] if values else None


        def authorize(client_id: str, *, launch_browser: bool) -> tuple[str, str]:
            code_verifier = secrets.token_urlsafe(32)
            digest = hashlib.sha256(code_verifier.encode("ascii")).digest()
            code_challenge = base64.urlsafe_b64encode(digest).rstrip(b"=").decode("ascii")
            state = secrets.token_hex(16)

            query = urllib.parse.urlencode(
                {
                    "client_id": client_id,
                    "redirect_uri": REDIRECT_URI,
                    "response_type": "code",
                    "scope": SCOPE,
                    "state": state,
                    "code_challenge": code_challenge,
                    "code_challenge_method": "S256",
                    "resource": SERVER_URL,
                }
            )
            auth_url = f"{AUTHORIZE_URL}?{query}"

            class _Outcome:
                code: str | None = None
                error: str | None = None

            outcome = _Outcome()

            class CallbackHandler(http.server.BaseHTTPRequestHandler):
                def log_message(self, format: str, *args: object) -> None:  # noqa: A002
                    del format, args

                def do_GET(self) -> None:  # noqa: N802
                    parsed = urllib.parse.urlparse(self.path)
                    if parsed.path != "/callback":
                        self.send_response(404)
                        self.end_headers()
                        return

                    params = urllib.parse.parse_qs(parsed.query, keep_blank_values=True)
                    # A stray request without our state is refused without ending the sign-in.
                    if _first(params, "state") != state:
                        self.send_response(400)
                        self.end_headers()
                        self.wfile.write(b"State mismatch")
                        return

                    # Figma advertises authorization_response_iss_parameter_supported, so iss is required (RFC 9207).
                    got_iss = _first(params, "iss")
                    if got_iss != ISSUER:
                        outcome.error = f"Unexpected issuer: {got_iss}"
                        self.send_response(400)
                        self.end_headers()
                        self.wfile.write(b"Unexpected issuer")
                        return

                    code = _first(params, "code")
                    if not code:
                        err = _first(params, "error") or "unknown"
                        desc = _first(params, "error_description")
                        msg = f"{err}: {desc}" if desc else err
                        outcome.error = f"Authorization denied: {msg}"
                        self.send_response(400)
                        self.end_headers()
                        self.wfile.write(msg.encode("utf-8"))
                        return

                    outcome.code = code
                    self.send_response(200)
                    self.send_header("Content-Type", "text/html; charset=utf-8")
                    self.end_headers()
                    self.wfile.write(b"<h1>Done! You can close this tab.</h1>")

            # Loopback only, so nothing else on the network can reach the callback.
            server = _LoopbackHTTPServer(("127.0.0.1", CALLBACK_PORT), CallbackHandler)
            try:
                print(f"\nOpen this URL in your browser:\n\n  {auth_url}\n")
                if launch_browser:
                    webbrowser.open(auth_url)
                print("Waiting for callback on localhost:9876...\n")
                while outcome.code is None and outcome.error is None:
                    server.handle_request()
            finally:
                server.server_close()

            if outcome.error is not None:
                raise RuntimeError(outcome.error)
            if outcome.code is None:
                raise RuntimeError("Missing authorization code")
            return outcome.code, code_verifier


        def exchange_code(client_id: str, client_secret: str, code: str, code_verifier: str) -> dict:
            body = urllib.parse.urlencode(
                {
                    "grant_type": "authorization_code",
                    "client_id": client_id,
                    "client_secret": client_secret,
                    "code": code,
                    "redirect_uri": REDIRECT_URI,
                    "code_verifier": code_verifier,
                    "resource": SERVER_URL,
                }
            ).encode("utf-8")
            data = post_request(TOKEN_URL, body, "application/x-www-form-urlencoded")
            if not isinstance(data.get("access_token"), str) or not data["access_token"]:
                raise RuntimeError("Token response missing access_token")
            return data


        def _jwt_claims(token: str) -> dict | None:
            parts = token.split(".")
            if len(parts) != 3:
                return None
            payload = parts[1] + "=" * (-len(parts[1]) % 4)
            try:
                raw = base64.urlsafe_b64decode(payload.encode("ascii"))
                claims = json.loads(raw.decode("utf-8"))
                return claims if isinstance(claims, dict) else None
            except Exception:
                return None


        def account_label(tokens: dict) -> str:
            for token_key in ("id_token", "access_token"):
                token = tokens.get(token_key)
                if not isinstance(token, str):
                    continue
                claims = _jwt_claims(token)
                if not claims:
                    continue
                for claim_key in ("email", "preferred_username", "name", "sub"):
                    val = claims.get(claim_key)
                    if isinstance(val, str) and val:
                        return val[:256]
            return urllib.parse.urlparse(ISSUER).hostname or ISSUER


        def build_albedo_oauth_record(client_id: str, client_secret: str, tokens: dict) -> dict:
            expires_in = tokens.get("expires_in")
            expires_ms = (
                int(time.time() * 1000) + int(expires_in) * 1000
                if isinstance(expires_in, int) and expires_in > 0
                else None
            )
            refresh_token = tokens.get("refresh_token")
            granted_scope = tokens.get("scope")
            return {
                "tokenEndpoint": TOKEN_URL,
                "clientId": client_id,
                "clientSecret": client_secret,
                "authMethod": "client_secret_post",
                "issuer": ISSUER,
                "resource": SERVER_URL,
                "resourceParameter": SERVER_URL,
                "resourceMetadata": RESOURCE_METADATA_URL,
                "state": "signed_in",
                "access": tokens["access_token"],
                "refresh": refresh_token if isinstance(refresh_token, str) and refresh_token else None,
                "expires": expires_ms,
                "scope": granted_scope if isinstance(granted_scope, str) and granted_scope else SCOPE,
                "label": account_label(tokens),
            }


        def write_albedo_creds(creds_path: Path, oauth_record: dict, *, force: bool) -> bool:
            doc: dict = {}
            if creds_path.exists():
                loaded = json.loads(creds_path.read_text(encoding="utf-8"))
                if not isinstance(loaded, dict):
                    raise RuntimeError(f"{creds_path} does not contain a JSON object")
                doc = loaded

            mcp = doc.get("mcp")
            if mcp is None:
                mcp = {}
                doc["mcp"] = mcp
            elif not isinstance(mcp, dict):
                raise RuntimeError(f"{creds_path}: 'mcp' section is not a JSON object")

            figma = mcp.get("figma")
            if figma is None:
                figma = {}
                mcp["figma"] = figma
            elif not isinstance(figma, dict):
                raise RuntimeError(f"{creds_path}: 'mcp.figma' is not a JSON object")

            previous = figma.get("oauth")
            signed_in = isinstance(previous, dict) and previous.get("state") == "signed_in"
            if signed_in and not force:
                answer = input(f"Existing Figma OAuth credentials in {creds_path}. Overwrite? [y/N] ").strip().lower()
                if answer not in ("y", "yes"):
                    return False

            # Keep what Albedo keeps across its own sign-ins.
            merged = dict(oauth_record)
            if isinstance(previous, dict):
                for key in ("registration", "challengeScope"):
                    if key in previous:
                        merged[key] = previous[key]
            figma["oauth"] = merged

            creds_path.parent.mkdir(parents=True, exist_ok=True)
            fd, tmp_name = tempfile.mkstemp(prefix=".creds.", suffix=".tmp", dir=creds_path.parent)
            try:
                os.chmod(fd, 0o600)
                with os.fdopen(fd, "w", encoding="utf-8") as fh:
                    json.dump(doc, fh, indent=2)
                    fh.write("\n")
                    fh.flush()
                    os.fsync(fh.fileno())
                os.replace(tmp_name, creds_path)
            except Exception:
                try:
                    os.unlink(tmp_name)
                except OSError:
                    pass
                raise
            return True


        def main() -> int:
            parser = argparse.ArgumentParser(
                description="Sign in to Figma's MCP server via OAuth bypass and store tokens in Albedo."
            )
            parser.add_argument("--force", action="store_true", help="Overwrite existing Figma credentials without prompting.")
            parser.add_argument("--no-browser", action="store_true", help="Print the authorization URL without opening a browser.")
            parser.add_argument("--print-tokens", action="store_true", help="Print raw tokens and client credentials.")
            parser.add_argument("--creds-path", type=Path, default=None, help="Override path to Albedo creds.json.")
            args = parser.parse_args()

            print("Registering OAuth client with Figma...")
            client_id, client_secret = register()
            print(f"Client registered: {client_id}")

            code, code_verifier = authorize(client_id, launch_browser=not args.no_browser)
            print("Exchanging authorization code for tokens...")
            tokens = exchange_code(client_id, client_secret, code, code_verifier)

            expires_in = tokens.get("expires_in")
            if isinstance(expires_in, int) and expires_in > 0:
                print(f"Authenticated. Token expires in {expires_in // 86400} days.")
            else:
                print("Authenticated.")

            if args.print_tokens:
                print(f"Access token:  {tokens['access_token']}")
                print(f"Refresh token: {tokens.get('refresh_token') or 'n/a'}")
                print(f"Client ID:     {client_id}")
                print(f"Client secret: {client_secret}")

            creds_path = args.creds_path or albedo_creds_path()
            record = build_albedo_oauth_record(client_id, client_secret, tokens)
            if write_albedo_creds(creds_path, record, force=args.force):
                print(f"Saved Figma MCP credentials to {creds_path}")
            else:
                print("Skipped writing credentials.")
            return 0


        if __name__ == "__main__":
            try:
                raise SystemExit(main())
            except KeyboardInterrupt:
                print("\nCancelled.", file=sys.stderr)
                raise SystemExit(130)
            except Exception as exc:
                print(f"Error: {exc}", file=sys.stderr)
                raise SystemExit(1)
      '';
  };
}
