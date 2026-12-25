#!/bin/bash
# Mail's and Chat's parts at 300%, today's left, better right.
D=~/aza/rebuild/design/better; T=~/aza/rebuild/.scratch/ui/shots2; C=$D/crops; cd "$(dirname "$0")"; export ROW=+append
for l in light dark; do ./crop.sh $C/mail-1-rows-$l.png $T/mail-today-inbox-$l.png:0,50,402,420 mail-inbox-$l:0,50,402,420
./crop.sh $C/mail-2-search-$l.png $T/mail-today-inbox-$l.png:0,700,402,174 mail-inbox-$l:0,700,402,174
./crop.sh $C/mail-3-message-$l.png $T/mail-today-message-$l.png:0,40,402,560 mail-message-$l:0,40,402,680
./crop.sh $C/mail-4-reply-bar-$l.png $T/mail-today-message-$l.png:0,740,402,134 mail-message-$l:0,740,402,134
./crop.sh $C/mail-5-writing-$l.png $T/mail-today-reply-$l.png:0,60,402,460 mail-reply-$l:0,160,402,400
./crop.sh $C/chat-1-top-$l.png $T/chat-today-list-$l.png:0,40,402,420 chat-list-$l:0,40,402,420
./crop.sh $C/chat-2-bottom-$l.png $T/chat-today-list-$l.png:0,640,402,234 chat-list-$l:0,640,402,234
./crop.sh $C/chat-3-room-$l.png $T/chat-today-room-$l.png:0,40,402,420 chat-room-$l:0,40,402,420
./crop.sh $C/chat-4-foot-$l.png $T/chat-today-room-$l.png:0,560,402,314 chat-room-$l:0,560,402,314
./crop.sh $C/chat-5-held-$l.png $T/chat-today-message-$l.png:0,180,402,620 chat-held-$l:0,180,402,620; done
