{ runCommand }:
# Only this empty public fixture belongs in the store. Never use a live wallet.
runCommand "empty-kdewallet" { } ''
  mkdir "$out"
  cp ${./kwallet/kdewallet.kwl} "$out/kdewallet.kwl"
  cp ${./kwallet/kdewallet.salt} "$out/kdewallet.salt"
''
