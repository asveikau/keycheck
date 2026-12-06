# sshd host key upgrade script
# Run with:
#    sh keycheck.sh
# Review it.  If the results look good and you agree, you can do:
#    sh keycheck.sh | sudo sh 

rsa_min=3070
rsa_rec=4096

ecdsa_min=384

comment() {
   echo '#' "$@"
}

action=false
advise() {
   action=true
}

advise_rm() {
   advise
   echo rm -f "$@"
}

advise_regen() {
   advise
   algo="$1"
   bits="$2"
   file="$3"

   echo rm -f "$file" "$file.pub"
   echo ssh-keygen -t "$algo" -b "$bits" -N \'\' -f "$file"
}

check_key() {
   file="$1"
   private="`echo $file|sed -e 's/\.pub$//'`"
   parsed="`ssh-keygen -lf "$file" 2>/dev/null`"
   bits="`echo $parsed |cut -d ' ' -f 1`"
   algo="`echo $parsed | sed -e 's/^.*(//' -e 's/).*$//' | tr '[:upper:]' '[:lower:]'`"

   case "$algo" in
   '')
      comment $file: could not parse key.  Consider removal.
      advise_rm "$file" "$private"
      ;;
   dsa|ed25519)
      comment $file: $algo is considered compromised.  Consider removal.
      advise_rm "$file" "$private"
      ;;
   *)
      eval "min=\${"$algo"_min-0}"
      eval "rec=\${"$algo"_rec}"
      if [ "$bits" -lt "$min" ]; then
         if [ "$rec" != '' ]; then
            recmsg="$rec is recommended."
         else
            rec="$min"
         fi
         comment $file: Bit size $bits is less than minimum $min. $recmsg
         advise_regen $algo $rec "$private" 
      else
         if [ "$rec" != '' ] && [ "$bits" -lt "$min" ]; then
            comment $file: Bit size $bits fits with recommendations, but $rec bits is advisable
            advise_regen $algo $rec "$private" 
         fi 
      fi
   esac
}

for keyfile in /etc/ssh/ssh_host_*_key; do
   check_key "$keyfile".pub
done

if ! $action ; then
   comment Nothing to do.
   exit 0
fi

sys="`uname -s`"

if [ $sys = "FreeBSD" ]; then
   . /etc/rc.conf
   if [ "${sshd_ed25519_enable-YES}" = "YES" ]; then
      comment Prevent FreeBSD from regenerating key
      echo echo 'sshd_ed25519_enable="NO"' '>>' /etc/rc.conf
   fi
fi

if [ "$sys" = "OpenBSD" ]; then
   echo rcctl restart sshd
else
   echo service sshd restart
fi
