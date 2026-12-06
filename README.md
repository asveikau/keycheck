# keycheck

In light of recent disclosures about crypographic weakness, this
script will check SSH host keys and regenerate them where they are
weak.

That is to say, RSA-4096 and ECDSA 384 are good, ed25519 not so much.

## usage

First, try to run:

    sh keycheck.sh

This will generate a shell script.  If you review it and like what
you see, try:

    sh keycheck.sh | sudo sh
