# One SDDM theme from Qylock. The whole repo is about 700 MB, so only the chosen
# theme is fetched, which is why each one has its own hash.
#
# To update: change rev, then replace the hash of each theme you use with the
# one Nix prints.
{
  lib,
  stdenvNoCC,
  fetchFromGitHub,
  theme ? "pixel-hollowknight",
}:
let
  # "clockwork/orbital" lives in themes/clockwork.
  dir = lib.head (lib.splitString "/" theme);

  hashes = {
    bioshock-infinite = "sha256-J6HEtGKmdOfyliV3jK8uEchZCRnkbO0r9I2sQEALi6Q=";
    clockwork = "sha256-8FdyOOuqd6twf3oHrkUpMIOX9iF5ehkxatZ3BVxuOe8=";
    dog-samurai = "sha256-gsWhHtipop38p/8um/3Htva1KxvyB5fBpfuby6xv70o=";
    enfield = "sha256-fikPLdbkL/sAufL+KqwF0XsM/xrzO/+hwA0iXLziwSo=";
    field = "sha256-QESTpH2oB9MhQ44H4S7I46z7Y1xsMeuIga09RlWEPhE=";
    forest = "sha256-rwHEUlDgOP8D4WrMt/fIqdgfrcX/ko9E5tApaLApTk0=";
    Genshin = "sha256-uM5TqAY5cC2zXTJstAfvEdxRdAHD+zbdHS8az03OSXY=";
    girl-coffee = "sha256-CENAdLdjNLwwQom+FrdZZm/v2KXQJ/3tSgqUWqTZSps=";
    girl-pillow = "sha256-VyhcUzXWjL8Hum1jZSwVq1s7Jr/Q0hyMqIKWL8NUJh4=";
    last-of-us = "sha256-xNtNJbMURknjqj6AS8HgVOIJyQKfUXKNx51EgvxCH7I=";
    man-bicycle = "sha256-PANGPGLb+mVFEVOsp2mD9Aq0aVNtiivYodbros+l/Rk=";
    material-you = "sha256-R+xY8ttq8pHjQ+JNDEdNbM1asuR8R1mV8DHR/miQ7zk=";
    material-you-dark = "sha256-G6gYFSwIZB7tbkozGS9t1vM1v9PeE+DjYwyWgYvX/2U=";
    minecraft = "sha256-GbsDA+nukx/GgDPXeAE0Xy7nb83+lH+5mi6Vs4YoLJo=";
    nier-automata = "sha256-LlKYhjcVWMfP7LeiuNc+41efR+WNfBodpaAi6CYO1hY=";
    ninesols = "sha256-ySxOHNr/TI3a5ozM9Z0tYh8/ivuWvpQhAWgkerQxFxY=";
    ninja_gaiden = "sha256-8TnVJbk5rLTZfHIHHdf4kcZLyAsCnkEGDmI6qUgOYzs=";
    nothing = "sha256-huoMKL71xF8oB71sA3shK0Phg5pdwjfY13771EwhJRw=";
    osu = "sha256-ZJGrm7UT8PHrTZeYtghc0vpQ7DWSrvrpUIxYN2ZiyJk=";
    osumania = "sha256-exW0mh3rh3t0iRwhEhieANJYuzLOiOWmY/kLfmOg6ds=";
    paper-mario = "sha256-wglQ5YWZygvo/Bc0t2xOXfsN0H5jSU9zZdUDfR501V0=";
    pixel-coffee = "sha256-OFYo35Xi2+3RrW4oBJINwk//ubrKPA3JP3wO8tU0uMQ=";
    pixel-cyberpunk = "sha256-kja+d2PTgVgJkBbC4vFUFkIOc7lHg69gWK/s/VJQlTI=";
    pixel-dusk-city = "sha256-uRrmAIWxaCjj3LJVHnGRVkrcbVq9zrfZHvIkeAEAcWM=";
    pixel-emerald = "sha256-CArroYR3iSSzuNka4hyrfX55SH2I8bxCXqHN0j6sdzQ=";
    pixel-hollowknight = "sha256-nhALe3StuX1SdMs7PAZnx4Je+Nu9zbvTSVYhpHsN7UI=";
    pixel-munchlax = "sha256-f2o4w4JKDNHlCRUpdeX5lVh5m6v1vMYdjbMFkuVAlBw=";
    pixel-night-city = "sha256-2bPg/EVxeCccFFb9wt7TpDsu0W7NHbp0K28DLQetOPw=";
    pixel-rainyroom = "sha256-A8NlicT8W+wgklyAznm9aGHf5bhW9cFPSyrQzcrMLyg=";
    pixel-sakura = "sha256-4nI3ZglNFZMud9hR15l4zNsrPWkuUzcwg7ey826vSuI=";
    pixel-skyscrapers = "sha256-ArIgwA0yUHL4sI8pjT0AdNRl+OdscGqVhMIIg9saOuc=";
    pixel-waterfall = "sha256-iquKcn/UfnNzFwIQqJtmEgHlUzmtPgJEAcMXmJsUcBU=";
    R1999_1 = "sha256-U+y8UCg4tPk+e7qWG+cSEQnrsZKm4eET6qtfZCjTl9Y=";
    R1999_2 = "sha256-1PWvFppvjpT5XspgiqrQujTSdpSyPF4LHXPsM6H5b2s=";
    skyrim = "sha256-gWrFekbmE8obxpEKtn7LiPcI4SC4RO+2FQnKR6Ptgs0=";
    star-rail = "sha256-EcI+/mJrxi+UeUnA17mCrK8O5I+H09aCCquD8qTiy7A=";
    sword = "sha256-L+QzM3xexLhwZ7AgyCnjsVru4oSuRnlZsscB2DF6UHc=";
    terraria = "sha256-KNQlcbdYlHqDAdVHVmCC9D+NcRuG/vDEOApnpGzScA8=";
    windows_7 = "sha256-wtP2xXkSZ1FkaWrIMJpuqEQ47/lTaggUJxxJC8kX3A8=";
    winter = "sha256-zVlW4JVD0B3+0hR4T5OCWf8x7Ndx3bKRZojy4P+2VSw=";
    women-umbrella = "sha256-7PTrbjktF9UU2a7BVYNcDrJV8G3U+FXJEj3fZEz8Lt4=";
    wuwa = "sha256-wo+2AbnjS56CLQzy2JEQ79ewK9XPmIWTzmLSQzGKGyI=";
  };
in
stdenvNoCC.mkDerivation {
  pname = "qylock-${dir}";
  version = "0-unstable-2026-12-03";

  src = fetchFromGitHub {
    owner = "Darkkal44";
    repo = "qylock";
    rev = "4bf1400a0383695fb6d3e12b28c35f996a3db9a4";
    sparseCheckout = [ "themes/${dir}" ];
    hash = hashes.${dir} or (throw "qylock: no theme called '${theme}'");
  };

  # The session switcher is small, dim text in the top-left corner; make it
  # easier to see. Clicking it steps through the sessions.
  postPatch = lib.optionalString (theme == "pixel-hollowknight") ''
    substituteInPlace themes/pixel-hollowknight/Main.qml --replace-fail \
      'opacity: sm.containsMouse ? 1.0 : 0.5; font.family: pf.name; font.pixelSize: 10 * s' \
      'opacity: 1.0; font.family: pf.name; font.pixelSize: 18 * s'
  '';

  dontBuild = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/share/sddm/themes
    cp -r themes/${dir} $out/share/sddm/themes/
    test -f $out/share/sddm/themes/${theme}/Main.qml
    runHook postInstall
  '';

  meta = {
    description = "Qylock login screen theme for SDDM";
    homepage = "https://github.com/Darkkal44/qylock";
    license = lib.licenses.gpl3Only;
    platforms = lib.platforms.linux;
  };
}
