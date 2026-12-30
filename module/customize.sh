# Magisk app installation
for script in service.sh watch.sh action.sh; do
  set_perm "$MODPATH/$script" 0 0 0755
done
