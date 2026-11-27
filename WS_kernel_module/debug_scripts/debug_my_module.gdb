set confirm off
set pagination off
set breakpoint pending on

b kernel/module/main.c:2741

b kernel/module/main.c:2741
commands
  silent
  set $reloc = "/tmp/my_module_reloc.ko"
  set $text = (unsigned long)mod->mem[0].base
  set $data = (unsigned long)mod->mem[1].base
  set $init_text = (unsigned long)mod->mem[4].base
  set $exit_text = (unsigned long)mod->mem[5].base

  if $exit_text != 0
    eval "add-symbol-file %s 0x%lx -s .data 0x%lx -s .init.text 0x%lx -s .exit.text 0x%lx", $reloc, $text, $data, $init_text, $exit_text
  else
    eval "add-symbol-file %s 0x%lx -s .data 0x%lx -s .init.text 0x%lx", $reloc, $text, $data, $init_text
  end
end