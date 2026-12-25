#!/bin/bash
# check.sh <folder of an app's Swift code> [--count]: fails an app that draws its own version of what AzaUI has.
# A line that must stay says why at its end: `// aza: a map's own colours`. Without a reason it doesn't count.
root=${1:?usage: check.sh <folder> [--count]}; words="$(dirname "$0")/words.txt"; bad=0
files() { (cd "$root" && git ls-files -z -co --exclude-standard -- '*.swift') | tr '\0' '\n' | grep -vE '(^|/)(\.before|AzaKit|[Tt]ests|Debug|Generated|protocol)/|\.generated\.swift$' | sed "s|^|$root/|" | tr '\n' '\0'; }
look() { # name, what to use, pattern
  local hits; hits=$(files | xargs -0 grep -nE "$3" 2>/dev/null | grep -vE '^[^:]+:[0-9]+:[[:space:]]*//' | grep -vE '// aza: .{4}|\.released\(at:'); [ -z "$hits" ] && return
  local n; n=$(wc -l <<<"$hits" | tr -d ' '); bad=$((bad + n)); echo "$n × $1 → $2"; [ "$MODE" = --count ] || cut -c1-170 <<<"$hits" | sed 's/^/    /'; }
MODE=$2
look "its own movement" "Motion: .touch .quick .move .lively, move { }, .motion(_, value:)" '\.(spring|snappy|smooth|bouncy|easeInOut|easeOut|easeIn|linear|interactiveSpring|interpolatingSpring|timingCurve)(\(|\)| *,)|withAnimation *(\{|\()|UIView\.animate|NSAnimationContext|CABasicAnimation|CASpringAnimation|\.animation\(\.'
look "its own corner" "Card, Corner.small .medium .large, Measure.card" 'cornerRadius: *[0-9]|cornerRadius *= *[0-9]|RoundedRectangle\([^)]*[0-9]'
look "its own type size" ".type(.title .heading .label .body .strong .detail .note)" '\.font\(\.system\(size|\.sized\([0-9]|\.font\(\.(largeTitle|title|title2|title3|headline|subheadline|body|callout|footnote|caption|caption2)|(UI|NS)Font\.(systemFont|boldSystemFont|preferredFont)'
look "its own colour" "Color.ground .card .ink .quiet .line .good .warn .bad, Appearance.shared.tint" 'Color\((red|white|hue|hex|\.sRGB|\.system|uiColor|nsColor)|UIColor\((red|white|hue)|NSColor\((red|white|hue|calibrated)|#colorLiteral|foregroundStyle\(\.(gray|blue|red|green|orange|yellow|pink|purple)'
look "its own haptic" "Haptic.tick .grab .done .no" 'UI(Selection|Impact|Notification)FeedbackGenerator|\.sensoryFeedback\('
look "its own settings" "SettingsPage and Setting" 'struct (Settings|Profile|Preferences)[A-Za-z]*(Row|Group|Section|Card|Form)|\bForm *\{|AppearanceSection\(|\.formStyle\('
look "its own swipe or dialog" "Row(swipes:), .asks" '\.swipeActions|\.confirmationDialog\(|\.alert\('
look "a wait without need" "show what's here; Working() for what he started; Bar(fraction)" 'ProgressView *(\(|\{)|UIActivityIndicator|NSProgressIndicator'
look "text in a colour too faint to read" "Color.quiet" 'Text\(.*foregroundStyle\((Color\.faint|\.tertiary|\.quaternary)'
# Words: one name for one thing. Only in what's between quotes, not in the code between two of them.
said=$(files | WORDS="$words" xargs -0 perl -ne '
  BEGIN { open W, "<", $ENV{WORDS}; while (<W>) { chomp; ($n, $y) = split /\t/; push @w, [$n, $y] if $n } }
  next if m{^\s*//} || m{// aza: .{4}};
  for $q (/"((?:[^"\\]|\\.)*)"/g) { for (@w) { print "$_->[0]\t$_->[1]\t$ARGV:$.: \"$q\"\n" if $q =~ /\b\Q$_->[0]\E\b/ && $q =~ / |^\Q$_->[0]\E$/ } }
  close ARGV if eof' 2>/dev/null)
if [ -n "$said" ]; then
  while IFS='	' read -r n no yes; do bad=$((bad + n)); echo "$n × “${no}” → “${yes}”"; [ "$MODE" = --count ] || awk -F'\t' -v w="$no" '$1 == w { print "    " $3 }' <<<"$said" | cut -c1-170; done < <(cut -f1,2 <<<"$said" | sort | uniq -c | sed -E 's/^ *([0-9]+) /\1	/')
fi
[ $bad = 0 ] && echo "$root: nothing of its own" || { echo "$bad places"; exit 1; }
