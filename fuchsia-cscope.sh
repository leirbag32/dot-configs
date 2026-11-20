#!/bin/sh
cd ~/fuchsia/fuchsia && find zircon src sdk -type f \( -name '*.c' -o -name '*.cc' -o -name '*.h' -o -name '*.S' \) \
  -not -path '*/third_party/*' > cscope.files && cscope -b -q -k -i cscope.files
