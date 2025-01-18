pragma Warnings (Off);
pragma Ada_95;
pragma Source_File_Name (ada_main, Spec_File_Name => "b~systeme.ads");
pragma Source_File_Name (ada_main, Body_File_Name => "b~systeme.adb");
pragma Suppress (Overflow_Check);

with System.Restrictions;
with Ada.Exceptions;

package body ada_main is

   E093 : Short_Integer; pragma Import (Ada, E093, "system__os_lib_E");
   E013 : Short_Integer; pragma Import (Ada, E013, "ada__exceptions_E");
   E018 : Short_Integer; pragma Import (Ada, E018, "system__soft_links_E");
   E046 : Short_Integer; pragma Import (Ada, E046, "system__exception_table_E");
   E059 : Short_Integer; pragma Import (Ada, E059, "ada__containers_E");
   E088 : Short_Integer; pragma Import (Ada, E088, "ada__io_exceptions_E");
   E074 : Short_Integer; pragma Import (Ada, E074, "ada__strings_E");
   E076 : Short_Integer; pragma Import (Ada, E076, "ada__strings__maps_E");
   E080 : Short_Integer; pragma Import (Ada, E080, "ada__strings__maps__constants_E");
   E064 : Short_Integer; pragma Import (Ada, E064, "interfaces__c_E");
   E047 : Short_Integer; pragma Import (Ada, E047, "system__exceptions_E");
   E104 : Short_Integer; pragma Import (Ada, E104, "system__object_reader_E");
   E069 : Short_Integer; pragma Import (Ada, E069, "system__dwarf_lines_E");
   E026 : Short_Integer; pragma Import (Ada, E026, "system__soft_links__initialize_E");
   E058 : Short_Integer; pragma Import (Ada, E058, "system__traceback__symbolic_E");
   E125 : Short_Integer; pragma Import (Ada, E125, "ada__strings__utf_encoding_E");
   E131 : Short_Integer; pragma Import (Ada, E131, "ada__tags_E");
   E123 : Short_Integer; pragma Import (Ada, E123, "ada__strings__text_buffers_E");
   E141 : Short_Integer; pragma Import (Ada, E141, "ada__streams_E");
   E153 : Short_Integer; pragma Import (Ada, E153, "system__file_control_block_E");
   E152 : Short_Integer; pragma Import (Ada, E152, "system__finalization_root_E");
   E150 : Short_Integer; pragma Import (Ada, E150, "ada__finalization_E");
   E149 : Short_Integer; pragma Import (Ada, E149, "system__file_io_E");
   E158 : Short_Integer; pragma Import (Ada, E158, "system__storage_pools_E");
   E156 : Short_Integer; pragma Import (Ada, E156, "system__finalization_masters_E");
   E190 : Short_Integer; pragma Import (Ada, E190, "system__task_info_E");
   E184 : Short_Integer; pragma Import (Ada, E184, "system__task_primitives__operations_E");
   E167 : Short_Integer; pragma Import (Ada, E167, "ada__calendar_E");
   E173 : Short_Integer; pragma Import (Ada, E173, "ada__calendar__delays_E");
   E175 : Short_Integer; pragma Import (Ada, E175, "ada__real_time_E");
   E139 : Short_Integer; pragma Import (Ada, E139, "ada__text_io_E");
   E241 : Short_Integer; pragma Import (Ada, E241, "system__direct_io_E");
   E160 : Short_Integer; pragma Import (Ada, E160, "system__pool_global_E");
   E236 : Short_Integer; pragma Import (Ada, E236, "system__sequential_io_E");
   E208 : Short_Integer; pragma Import (Ada, E208, "system__tasking__initialization_E");
   E216 : Short_Integer; pragma Import (Ada, E216, "system__tasking__protected_objects_E");
   E218 : Short_Integer; pragma Import (Ada, E218, "system__tasking__protected_objects__entries_E");
   E222 : Short_Integer; pragma Import (Ada, E222, "system__tasking__queuing_E");
   E226 : Short_Integer; pragma Import (Ada, E226, "system__tasking__stages_E");
   E121 : Short_Integer; pragma Import (Ada, E121, "types_E");
   E119 : Short_Integer; pragma Import (Ada, E119, "dependances_machine_E");
   E011 : Short_Integer; pragma Import (Ada, E011, "memory_E");
   E006 : Short_Integer; pragma Import (Ada, E006, "asm_code_E");
   E197 : Short_Integer; pragma Import (Ada, E197, "kalinda_E");
   E171 : Short_Integer; pragma Import (Ada, E171, "floppy_drvr_E");
   E231 : Short_Integer; pragma Import (Ada, E231, "keyboard_drvr_E");
   E233 : Short_Integer; pragma Import (Ada, E233, "mouse_drvr_E");
   E200 : Short_Integer; pragma Import (Ada, E200, "video_drvr_E");
   E198 : Short_Integer; pragma Import (Ada, E198, "globales_E");
   E164 : Short_Integer; pragma Import (Ada, E164, "finder_code_E");
   E002 : Short_Integer; pragma Import (Ada, E002, "systeme_E");

   Sec_Default_Sized_Stacks : array (1 .. 1) of aliased System.Secondary_Stack.SS_Stack (System.Parameters.Runtime_Default_Sec_Stack_Size);

   Local_Priority_Specific_Dispatching : constant String := "";
   Local_Interrupt_States : constant String := "";

   Is_Elaborated : Boolean := False;

   procedure finalize_library is
   begin
      E218 := E218 - 1;
      declare
         procedure F1;
         pragma Import (Ada, F1, "system__tasking__protected_objects__entries__finalize_spec");
      begin
         F1;
      end;
      E236 := E236 - 1;
      declare
         procedure F2;
         pragma Import (Ada, F2, "system__sequential_io__finalize_spec");
      begin
         F2;
      end;
      E160 := E160 - 1;
      declare
         procedure F3;
         pragma Import (Ada, F3, "system__pool_global__finalize_spec");
      begin
         F3;
      end;
      E241 := E241 - 1;
      declare
         procedure F4;
         pragma Import (Ada, F4, "system__direct_io__finalize_spec");
      begin
         F4;
      end;
      E139 := E139 - 1;
      declare
         procedure F5;
         pragma Import (Ada, F5, "ada__text_io__finalize_spec");
      begin
         F5;
      end;
      E156 := E156 - 1;
      declare
         procedure F6;
         pragma Import (Ada, F6, "system__finalization_masters__finalize_spec");
      begin
         F6;
      end;
      declare
         procedure F7;
         pragma Import (Ada, F7, "system__file_io__finalize_body");
      begin
         E149 := E149 - 1;
         F7;
      end;
      declare
         procedure Reraise_Library_Exception_If_Any;
            pragma Import (Ada, Reraise_Library_Exception_If_Any, "__gnat_reraise_library_exception_if_any");
      begin
         Reraise_Library_Exception_If_Any;
      end;
   end finalize_library;

   procedure adafinal is
      procedure s_stalib_adafinal;
      pragma Import (Ada, s_stalib_adafinal, "system__standard_library__adafinal");

      procedure Runtime_Finalize;
      pragma Import (C, Runtime_Finalize, "__gnat_runtime_finalize");

   begin
      if not Is_Elaborated then
         return;
      end if;
      Is_Elaborated := False;
      Runtime_Finalize;
      s_stalib_adafinal;
   end adafinal;

   type No_Param_Proc is access procedure;
   pragma Favor_Top_Level (No_Param_Proc);

   procedure adainit is
      Main_Priority : Integer;
      pragma Import (C, Main_Priority, "__gl_main_priority");
      Time_Slice_Value : Integer;
      pragma Import (C, Time_Slice_Value, "__gl_time_slice_val");
      WC_Encoding : Character;
      pragma Import (C, WC_Encoding, "__gl_wc_encoding");
      Locking_Policy : Character;
      pragma Import (C, Locking_Policy, "__gl_locking_policy");
      Queuing_Policy : Character;
      pragma Import (C, Queuing_Policy, "__gl_queuing_policy");
      Task_Dispatching_Policy : Character;
      pragma Import (C, Task_Dispatching_Policy, "__gl_task_dispatching_policy");
      Priority_Specific_Dispatching : System.Address;
      pragma Import (C, Priority_Specific_Dispatching, "__gl_priority_specific_dispatching");
      Num_Specific_Dispatching : Integer;
      pragma Import (C, Num_Specific_Dispatching, "__gl_num_specific_dispatching");
      Main_CPU : Integer;
      pragma Import (C, Main_CPU, "__gl_main_cpu");
      Interrupt_States : System.Address;
      pragma Import (C, Interrupt_States, "__gl_interrupt_states");
      Num_Interrupt_States : Integer;
      pragma Import (C, Num_Interrupt_States, "__gl_num_interrupt_states");
      Unreserve_All_Interrupts : Integer;
      pragma Import (C, Unreserve_All_Interrupts, "__gl_unreserve_all_interrupts");
      Detect_Blocking : Integer;
      pragma Import (C, Detect_Blocking, "__gl_detect_blocking");
      Default_Stack_Size : Integer;
      pragma Import (C, Default_Stack_Size, "__gl_default_stack_size");
      Default_Secondary_Stack_Size : System.Parameters.Size_Type;
      pragma Import (C, Default_Secondary_Stack_Size, "__gnat_default_ss_size");
      Bind_Env_Addr : System.Address;
      pragma Import (C, Bind_Env_Addr, "__gl_bind_env_addr");

      procedure Runtime_Initialize (Install_Handler : Integer);
      pragma Import (C, Runtime_Initialize, "__gnat_runtime_initialize");

      Finalize_Library_Objects : No_Param_Proc;
      pragma Import (C, Finalize_Library_Objects, "__gnat_finalize_library_objects");
      Binder_Sec_Stacks_Count : Natural;
      pragma Import (Ada, Binder_Sec_Stacks_Count, "__gnat_binder_ss_count");
      Default_Sized_SS_Pool : System.Address;
      pragma Import (Ada, Default_Sized_SS_Pool, "__gnat_default_ss_pool");

   begin
      if Is_Elaborated then
         return;
      end if;
      Is_Elaborated := True;
      Main_Priority := -1;
      Time_Slice_Value := -1;
      WC_Encoding := 'b';
      Locking_Policy := ' ';
      Queuing_Policy := ' ';
      Task_Dispatching_Policy := ' ';
      System.Restrictions.Run_Time_Restrictions :=
        (Set =>
          (False, False, False, False, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, True, False, False, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, False),
         Value => (0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
         Violated =>
          (False, False, False, False, True, True, False, False, 
           True, False, False, True, True, True, True, False, 
           False, False, False, True, False, False, True, True, 
           False, True, True, False, True, True, True, True, 
           False, False, False, False, False, True, False, False, 
           True, False, False, False, False, True, False, True, 
           False, True, True, False, False, True, False, False, 
           False, True, False, False, False, False, False, True, 
           False, True, True, True, False, False, True, False, 
           True, True, True, False, True, True, False, True, 
           True, True, True, False, False, False, False, False, 
           False, False, False, False, True, True, True, False, 
           False, False),
         Count => (0, 0, 0, 0, 6, 6, 6, 0, 0, 0),
         Unknown => (False, False, False, False, False, False, True, False, False, False));
      Priority_Specific_Dispatching :=
        Local_Priority_Specific_Dispatching'Address;
      Num_Specific_Dispatching := 0;
      Main_CPU := -1;
      Interrupt_States := Local_Interrupt_States'Address;
      Num_Interrupt_States := 0;
      Unreserve_All_Interrupts := 0;
      Detect_Blocking := 0;
      Default_Stack_Size := -1;

      ada_main'Elab_Body;
      Default_Secondary_Stack_Size := System.Parameters.Runtime_Default_Sec_Stack_Size;
      Binder_Sec_Stacks_Count := 1;
      Default_Sized_SS_Pool := Sec_Default_Sized_Stacks'Address;

      Runtime_Initialize (1);

      Finalize_Library_Objects := finalize_library'access;

      Ada.Exceptions'Elab_Spec;
      System.Soft_Links'Elab_Spec;
      System.Exception_Table'Elab_Body;
      E046 := E046 + 1;
      Ada.Containers'Elab_Spec;
      E059 := E059 + 1;
      Ada.Io_Exceptions'Elab_Spec;
      E088 := E088 + 1;
      Ada.Strings'Elab_Spec;
      E074 := E074 + 1;
      Ada.Strings.Maps'Elab_Spec;
      E076 := E076 + 1;
      Ada.Strings.Maps.Constants'Elab_Spec;
      E080 := E080 + 1;
      Interfaces.C'Elab_Spec;
      E064 := E064 + 1;
      System.Exceptions'Elab_Spec;
      E047 := E047 + 1;
      System.Object_Reader'Elab_Spec;
      E104 := E104 + 1;
      System.Dwarf_Lines'Elab_Spec;
      E069 := E069 + 1;
      System.Os_Lib'Elab_Body;
      E093 := E093 + 1;
      System.Soft_Links.Initialize'Elab_Body;
      E026 := E026 + 1;
      E018 := E018 + 1;
      System.Traceback.Symbolic'Elab_Body;
      E058 := E058 + 1;
      E013 := E013 + 1;
      Ada.Strings.Utf_Encoding'Elab_Spec;
      E125 := E125 + 1;
      Ada.Tags'Elab_Spec;
      Ada.Tags'Elab_Body;
      E131 := E131 + 1;
      Ada.Strings.Text_Buffers'Elab_Spec;
      E123 := E123 + 1;
      Ada.Streams'Elab_Spec;
      E141 := E141 + 1;
      System.File_Control_Block'Elab_Spec;
      E153 := E153 + 1;
      System.Finalization_Root'Elab_Spec;
      E152 := E152 + 1;
      Ada.Finalization'Elab_Spec;
      E150 := E150 + 1;
      System.File_Io'Elab_Body;
      E149 := E149 + 1;
      System.Storage_Pools'Elab_Spec;
      E158 := E158 + 1;
      System.Finalization_Masters'Elab_Spec;
      System.Finalization_Masters'Elab_Body;
      E156 := E156 + 1;
      System.Task_Info'Elab_Spec;
      E190 := E190 + 1;
      System.Task_Primitives.Operations'Elab_Body;
      E184 := E184 + 1;
      Ada.Calendar'Elab_Spec;
      Ada.Calendar'Elab_Body;
      E167 := E167 + 1;
      Ada.Calendar.Delays'Elab_Body;
      E173 := E173 + 1;
      Ada.Real_Time'Elab_Spec;
      Ada.Real_Time'Elab_Body;
      E175 := E175 + 1;
      Ada.Text_Io'Elab_Spec;
      Ada.Text_Io'Elab_Body;
      E139 := E139 + 1;
      System.Direct_Io'Elab_Spec;
      System.Direct_Io'Elab_Body;
      E241 := E241 + 1;
      System.Pool_Global'Elab_Spec;
      System.Pool_Global'Elab_Body;
      E160 := E160 + 1;
      System.Sequential_Io'Elab_Spec;
      System.Sequential_Io'Elab_Body;
      E236 := E236 + 1;
      System.Tasking.Initialization'Elab_Body;
      E208 := E208 + 1;
      System.Tasking.Protected_Objects'Elab_Body;
      E216 := E216 + 1;
      System.Tasking.Protected_Objects.Entries'Elab_Spec;
      E218 := E218 + 1;
      System.Tasking.Queuing'Elab_Body;
      E222 := E222 + 1;
      System.Tasking.Stages'Elab_Body;
      E226 := E226 + 1;
      TYPES'ELAB_BODY;
      E121 := E121 + 1;
      DEPENDANCES_MACHINE'ELAB_SPEC;
      E119 := E119 + 1;
      MEMORY'ELAB_SPEC;
      MEMORY'ELAB_BODY;
      E011 := E011 + 1;
      ASM_CODE'ELAB_SPEC;
      E006 := E006 + 1;
      KALINDA'ELAB_SPEC;
      E231 := E231 + 1;
      VIDEO_DRVR'ELAB_BODY;
      E200 := E200 + 1;
      GLOBALES'ELAB_SPEC;
      E198 := E198 + 1;
      KALINDA'ELAB_BODY;
      E197 := E197 + 1;
      FLOPPY_DRVR'ELAB_BODY;
      E171 := E171 + 1;
      MOUSE_DRVR'ELAB_BODY;
      E233 := E233 + 1;
      FINDER_CODE'ELAB_BODY;
      E164 := E164 + 1;
      E002 := E002 + 1;
   end adainit;

   procedure Ada_Main_Program;
   pragma Import (Ada, Ada_Main_Program, "_ada_systeme");

   function main
     (argc : Integer;
      argv : System.Address;
      envp : System.Address)
      return Integer
   is
      procedure Initialize (Addr : System.Address);
      pragma Import (C, Initialize, "__gnat_initialize");

      procedure Finalize;
      pragma Import (C, Finalize, "__gnat_finalize");
      SEH : aliased array (1 .. 2) of Integer;

      Ensure_Reference : aliased System.Address := Ada_Main_Program_Name'Address;
      pragma Volatile (Ensure_Reference);

   begin
      if gnat_argc = 0 then
         gnat_argc := argc;
         gnat_argv := argv;
      end if;
      gnat_envp := envp;

      Initialize (SEH'Address);
      adainit;
      Ada_Main_Program;
      adafinal;
      Finalize;
      return (gnat_exit_status);
   end;

--  BEGIN Object file/option list
   --   ./ada.o
   --   ./a-charac.o
   --   ./a-chlat1.o
   --   ./a-tasini.o
   --   ./interfac.o
   --   ./system.o
   --   ./s-atoope.o
   --   ./s-bytswa.o
   --   ./s-imgint.o
   --   ./s-imglli.o
   --   ./s-imgllli.o
   --   ./s-io.o
   --   ./s-maccod.o
   --   ./machcode.o
   --   ./s-parame.o
   --   ./s-crtl.o
   --   ./i-cstrea.o
   --   ./s-osprim.o
   --   ./s-restri.o
   --   ./s-stoele.o
   --   ./s-stache.o
   --   ./s-strhas.o
   --   ./s-htable.o
   --   ./s-string.o
   --   ./s-traent.o
   --   ./s-unstyp.o
   --   ./s-imguns.o
   --   ./s-wchcon.o
   --   ./s-wchjis.o
   --   ./s-wchcnv.o
   --   ./s-bituti.o
   --   ./s-bitfie.o
   --   ./s-conca2.o
   --   ./s-conca3.o
   --   ./s-conca4.o
   --   ./s-conca5.o
   --   ./s-stausa.o
   --   ./s-conca6.o
   --   ./s-conca7.o
   --   ./s-conca8.o
   --   ./s-conca9.o
   --   ./s-traceb.o
   --   ./s-excdeb.o
   --   ./s-valuti.o
   --   ./s-valllu.o
   --   ./s-vallli.o
   --   ./s-wchstw.o
   --   ./a-elchha.o
   --   ./a-exctra.o
   --   ./s-addima.o
   --   ./s-bitops.o
   --   ./s-boustr.o
   --   ./s-casuti.o
   --   ./s-exctab.o
   --   ./a-contai.o
   --   ./a-ioexce.o
   --   ./a-string.o
   --   ./a-strmap.o
   --   ./a-stmaco.o
   --   ./i-c.o
   --   ./s-atopri.o
   --   ./s-except.o
   --   ./s-excmac.o
   --   ./a-chahan.o
   --   ./s-aotase.o
   --   ./s-exctra.o
   --   ./s-memory.o
   --   ./s-mmap.o
   --   ./s-mmauni.o
   --   ./s-mmosin.o
   --   ./s-objrea.o
   --   ./s-dwalin.o
   --   ./s-os_lib.o
   --   ./s-secsta.o
   --   ./s-soliin.o
   --   ./s-soflin.o
   --   ./s-stalib.o
   --   ./s-trasym.o
   --   ./a-except.o
   --   ./a-einuoc.o
   --   ./a-stuten.o
   --   ./a-suewst.o
   --   ./a-suezst.o
   --   ./a-tags.o
   --   ./a-sttebu.o
   --   ./a-stbuut.o
   --   ./ioexcept.o
   --   ./s-linux.o
   --   ./s-multip.o
   --   ./s-oscons.o
   --   ./s-osinte.o
   --   ./s-putima.o
   --   ./a-stream.o
   --   ./s-ficobl.o
   --   ./s-finroo.o
   --   ./a-finali.o
   --   ./s-fileio.o
   --   ./s-stopoo.o
   --   ./s-finmas.o
   --   ./s-tasinf.o
   --   ./s-taspri.o
   --   ./s-intman.o
   --   ./s-tasdeb.o
   --   ./s-taprop.o
   --   ./s-taskin.o
   --   ./a-calend.o
   --   ./a-caldel.o
   --   ./a-reatim.o
   --   ./a-textio.o
   --   ./calendar.o
   --   ./s-direio.o
   --   ./s-pooglo.o
   --   ./s-sequio.o
   --   ./s-solita.o
   --   ./s-tataat.o
   --   ./s-tasini.o
   --   ./s-taprob.o
   --   ./s-tpoben.o
   --   ./s-tasque.o
   --   ./s-tasuti.o
   --   ./s-tpobop.o
   --   ./s-taenca.o
   --   ./s-tasren.o
   --   ./s-tassta.o
   --   ./text_io.o
   --   ./dispatch.o
   --   ./types.o
   --   ./dependances_machine.o
   --   ./memory.o
   --   ./asm_code.o
   --   ./keyboard_drvr.o
   --   ./video_drvr.o
   --   ./globales.o
   --   ./kalinda.o
   --   ./floppy_drvr.o
   --   ./mouse_drvr.o
   --   ./finder_code.o
   --   ./systeme.o
   --   -L./
   --   -L/home/vmo/Documents/ada83_git/ada-83-kalinda/build_x86_64_linux/
   --   -L../build_x86_64_linux/
   --   -L/usr/lib/gcc/x86_64-linux-gnu/12/adalib/
   --   -shared
   --   -lgnarl-12
   --   -lgnat-12
   --   -lrt
   --   -lpthread
   --   -ldl
--  END Object file/option list   

end ada_main;
