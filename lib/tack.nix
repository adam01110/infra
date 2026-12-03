{lib}: let
  inherit (lib) fixedWidthNumber;
in {
  # Build-mode fetch pins are bare store paths, so the date comes from _meta.
  unstableVersion = meta: let
    # Civil-from-days algorithm on a March-based year, shifted to 0000-03-01.
    days = meta.lastModified / 86400 + 719468;
    era = days / 146097;
    dayOfEra = days - era * 146097;
    yearOfEra = (dayOfEra - dayOfEra / 1460 + dayOfEra / 36524 - dayOfEra / 146096) / 365;
    dayOfYear = dayOfEra - (365 * yearOfEra + yearOfEra / 4 - yearOfEra / 100);
    marchMonth = (5 * dayOfYear + 2) / 153;
    day = dayOfYear - (153 * marchMonth + 2) / 5 + 1;
    # January and February belong to the next calendar year.
    isJanOrFeb = marchMonth >= 10;
    month =
      if isJanOrFeb
      then marchMonth - 9
      else marchMonth + 3;
    year =
      yearOfEra
      + era * 400
      + (
        if isJanOrFeb
        then 1
        else 0
      );
  in "0-unstable-${toString year}-${fixedWidthNumber 2 month}-${fixedWidthNumber 2 day}";
}
