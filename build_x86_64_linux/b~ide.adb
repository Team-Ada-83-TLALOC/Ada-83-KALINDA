pragma Warnings (Off);
pragma Ada_95;
pragma Source_File_Name (ada_main, Spec_File_Name => "b~ide.ads");
pragma Source_File_Name (ada_main, Body_File_Name => "b~ide.adb");
pragma Suppress (Overflow_Check);

with System.Restrictions;
with Ada.Exceptions;

package body ada_main is

   E091 : Short_Integer; pragma Import (Ada, E091, "system__os_lib_E");
   E012 : Short_Integer; pragma Import (Ada, E012, "ada__exceptions_E");
   E017 : Short_Integer; pragma Import (Ada, E017, "system__soft_links_E");
   E035 : Short_Integer; pragma Import (Ada, E035, "system__exception_table_E");
   E058 : Short_Integer; pragma Import (Ada, E058, "ada__containers_E");
   E086 : Short_Integer; pragma Import (Ada, E086, "ada__io_exceptions_E");
   E042 : Short_Integer; pragma Import (Ada, E042, "ada__numerics_E");
   E073 : Short_Integer; pragma Import (Ada, E073, "ada__strings_E");
   E075 : Short_Integer; pragma Import (Ada, E075, "ada__strings__maps_E");
   E078 : Short_Integer; pragma Import (Ada, E078, "ada__strings__maps__constants_E");
   E063 : Short_Integer; pragma Import (Ada, E063, "interfaces__c_E");
   E036 : Short_Integer; pragma Import (Ada, E036, "system__exceptions_E");
   E100 : Short_Integer; pragma Import (Ada, E100, "system__object_reader_E");
   E068 : Short_Integer; pragma Import (Ada, E068, "system__dwarf_lines_E");
   E025 : Short_Integer; pragma Import (Ada, E025, "system__soft_links__initialize_E");
   E057 : Short_Integer; pragma Import (Ada, E057, "system__traceback__symbolic_E");
   E041 : Short_Integer; pragma Import (Ada, E041, "system__img_int_E");
   E081 : Short_Integer; pragma Import (Ada, E081, "system__img_uns_E");
   E119 : Short_Integer; pragma Import (Ada, E119, "ada__strings__utf_encoding_E");
   E127 : Short_Integer; pragma Import (Ada, E127, "ada__tags_E");
   E117 : Short_Integer; pragma Import (Ada, E117, "ada__strings__text_buffers_E");
   E142 : Short_Integer; pragma Import (Ada, E142, "ada__streams_E");
   E154 : Short_Integer; pragma Import (Ada, E154, "system__file_control_block_E");
   E153 : Short_Integer; pragma Import (Ada, E153, "system__finalization_root_E");
   E151 : Short_Integer; pragma Import (Ada, E151, "ada__finalization_E");
   E150 : Short_Integer; pragma Import (Ada, E150, "system__file_io_E");
   E161 : Short_Integer; pragma Import (Ada, E161, "system__storage_pools_E");
   E159 : Short_Integer; pragma Import (Ada, E159, "system__finalization_masters_E");
   E196 : Short_Integer; pragma Import (Ada, E196, "system__task_info_E");
   E170 : Short_Integer; pragma Import (Ada, E170, "ada__calendar_E");
   E180 : Short_Integer; pragma Import (Ada, E180, "ada__calendar__delays_E");
   E140 : Short_Integer; pragma Import (Ada, E140, "ada__text_io_E");
   E208 : Short_Integer; pragma Import (Ada, E208, "system__direct_io_E");
   E163 : Short_Integer; pragma Import (Ada, E163, "system__pool_global_E");
   E244 : Short_Integer; pragma Import (Ada, E244, "system__sequential_io_E");
   E134 : Short_Integer; pragma Import (Ada, E134, "system__img_llli_E");
   E199 : Short_Integer; pragma Import (Ada, E199, "system__img_lli_E");
   E190 : Short_Integer; pragma Import (Ada, E190, "system__task_primitives__operations_E");
   E182 : Short_Integer; pragma Import (Ada, E182, "ada__real_time_E");
   E216 : Short_Integer; pragma Import (Ada, E216, "system__tasking__initialization_E");
   E226 : Short_Integer; pragma Import (Ada, E226, "system__tasking__protected_objects_E");
   E228 : Short_Integer; pragma Import (Ada, E228, "system__tasking__protected_objects__entries_E");
   E224 : Short_Integer; pragma Import (Ada, E224, "system__tasking__queuing_E");
   E210 : Short_Integer; pragma Import (Ada, E210, "system__tasking__stages_E");
   E115 : Short_Integer; pragma Import (Ada, E115, "types_E");
   E113 : Short_Integer; pragma Import (Ada, E113, "dependances_machine_E");
   E010 : Short_Integer; pragma Import (Ada, E010, "memory_E");
   E005 : Short_Integer; pragma Import (Ada, E005, "asm_code_E");
   E178 : Short_Integer; pragma Import (Ada, E178, "kalinda_E");
   E206 : Short_Integer; pragma Import (Ada, E206, "floppy_drvr_E");
   E239 : Short_Integer; pragma Import (Ada, E239, "keyboard_drvr_E");
   E241 : Short_Integer; pragma Import (Ada, E241, "mouse_drvr_E");
   E246 : Short_Integer; pragma Import (Ada, E246, "video_drvr_E");
   E176 : Short_Integer; pragma Import (Ada, E176, "globales_E");
   E167 : Short_Integer; pragma Import (Ada, E167, "ide_code_E");

   Sec_Default_Sized_Stacks : array (1 .. 1) of aliased System.Secondary_Stack.SS_Stack (System.Parameters.Runtime_Default_Sec_Stack_Size);

   Local_Priority_Specific_Dispatching : constant String := "";
   Local_Interrupt_States : constant String := "";

   Is_Elaborated : Boolean := False;

   procedure finalize_library is
   begin
      E228 := E228 - 1;
      declare
         procedure F1;
         pragma Import (Ada, F1, "system__tasking__protected_objects__entries__finalize_spec");
      begin
         F1;
      end;
      E244 := E244 - 1;
      declare
         procedure F2;
         pragma Import (Ada, F2, "system__sequential_io__finalize_spec");
      begin
         F2;
      end;
      E163 := E163 - 1;
      declare
         procedure F3;
         pragma Import (Ada, F3, "system__pool_global__finalize_spec");
      begin
         F3;
      end;
      E208 := E208 - 1;
      declare
         procedure F4;
         pragma Import (Ada, F4, "system__direct_io__finalize_spec");
      begin
         F4;
      end;
      E140 := E140 - 1;
      declare
         procedure F5;
         pragma Import (Ada, F5, "ada__text_io__finalize_spec");
      begin
         F5;
      end;
      E159 := E159 - 1;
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
         E150 := E150 - 1;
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
           False, False, False, True, False, False, False, False, 
           False, False, False, False, False, False, False, False, 
           False, False, False, False),
         Value => (0, 0, 0, 0, 0, 0, 0, 0, 0, 0),
         Violated =>
          (False, False, False, False, True, True, False, False, 
           True, False, False, True, True, True, True, False, 
           False, False, False, True, False, False, True, True, 
           False, True, True, False, True, True, True, True, 
           False, False, False, False, False, False, True, False, 
           False, True, False, False, False, False, True, False, 
           True, False, True, True, False, False, True, False, 
           False, False, True, False, False, False, False, False, 
           False, True, False, True, True, True, False, False, 
           True, False, True, True, True, False, True, True, 
           False, True, True, True, True, False, False, False, 
           False, False, False, False, False, False, True, True, 
           True, False, False, False),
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
      E035 := E035 + 1;
      Ada.Containers'Elab_Spec;
      E058 := E058 + 1;
      Ada.Io_Exceptions'Elab_Spec;
      E086 := E086 + 1;
      Ada.Numerics'Elab_Spec;
      E042 := E042 + 1;
      Ada.Strings'Elab_Spec;
      E073 := E073 + 1;
      Ada.Strings.Maps'Elab_Spec;
      E075 := E075 + 1;
      Ada.Strings.Maps.Constants'Elab_Spec;
      E078 := E078 + 1;
      Interfaces.C'Elab_Spec;
      E063 := E063 + 1;
      System.Exceptions'Elab_Spec;
      E036 := E036 + 1;
      System.Object_Reader'Elab_Spec;
      E100 := E100 + 1;
      System.Dwarf_Lines'Elab_Spec;
      System.Os_Lib'Elab_Body;
      E091 := E091 + 1;
      System.Soft_Links.Initialize'Elab_Body;
      E025 := E025 + 1;
      E017 := E017 + 1;
      System.Traceback.Symbolic'Elab_Body;
      E057 := E057 + 1;
      System.Img_Int'Elab_Spec;
      E041 := E041 + 1;
      E012 := E012 + 1;
      System.Img_Uns'Elab_Spec;
      E081 := E081 + 1;
      E068 := E068 + 1;
      Ada.Strings.Utf_Encoding'Elab_Spec;
      E119 := E119 + 1;
      Ada.Tags'Elab_Spec;
      Ada.Tags'Elab_Body;
      E127 := E127 + 1;
      Ada.Strings.Text_Buffers'Elab_Spec;
      E117 := E117 + 1;
      Ada.Streams'Elab_Spec;
      E142 := E142 + 1;
      System.File_Control_Block'Elab_Spec;
      E154 := E154 + 1;
      System.Finalization_Root'Elab_Spec;
      E153 := E153 + 1;
      Ada.Finalization'Elab_Spec;
      E151 := E151 + 1;
      System.File_Io'Elab_Body;
      E150 := E150 + 1;
      System.Storage_Pools'Elab_Spec;
      E161 := E161 + 1;
      System.Finalization_Masters'Elab_Spec;
      System.Finalization_Masters'Elab_Body;
      E159 := E159 + 1;
      System.Task_Info'Elab_Spec;
      E196 := E196 + 1;
      Ada.Calendar'Elab_Spec;
      Ada.Calendar'Elab_Body;
      E170 := E170 + 1;
      Ada.Calendar.Delays'Elab_Body;
      E180 := E180 + 1;
      Ada.Text_Io'Elab_Spec;
      Ada.Text_Io'Elab_Body;
      E140 := E140 + 1;
      System.Direct_Io'Elab_Spec;
      System.Direct_Io'Elab_Body;
      E208 := E208 + 1;
      System.Pool_Global'Elab_Spec;
      System.Pool_Global'Elab_Body;
      E163 := E163 + 1;
      System.Sequential_Io'Elab_Spec;
      System.Sequential_Io'Elab_Body;
      E244 := E244 + 1;
      System.Img_Llli'Elab_Spec;
      E134 := E134 + 1;
      System.Img_Lli'Elab_Spec;
      E199 := E199 + 1;
      System.Task_Primitives.Operations'Elab_Body;
      E190 := E190 + 1;
      Ada.Real_Time'Elab_Spec;
      Ada.Real_Time'Elab_Body;
      E182 := E182 + 1;
      System.Tasking.Initialization'Elab_Body;
      E216 := E216 + 1;
      System.Tasking.Protected_Objects'Elab_Body;
      E226 := E226 + 1;
      System.Tasking.Protected_Objects.Entries'Elab_Spec;
      E228 := E228 + 1;
      System.Tasking.Queuing'Elab_Body;
      E224 := E224 + 1;
      System.Tasking.Stages'Elab_Body;
      E210 := E210 + 1;
      TYPES'ELAB_BODY;
      E115 := E115 + 1;
      DEPENDANCES_MACHINE'ELAB_SPEC;
      E113 := E113 + 1;
      MEMORY'ELAB_SPEC;
      MEMORY'ELAB_BODY;
      E010 := E010 + 1;
      ASM_CODE'ELAB_SPEC;
      E005 := E005 + 1;
      KALINDA'ELAB_SPEC;
      E239 := E239 + 1;
      VIDEO_DRVR'ELAB_BODY;
      E246 := E246 + 1;
      GLOBALES'ELAB_SPEC;
      E176 := E176 + 1;
      KALINDA'ELAB_BODY;
      E178 := E178 + 1;
      FLOPPY_DRVR'ELAB_BODY;
      E206 := E206 + 1;
      MOUSE_DRVR'ELAB_BODY;
      E241 := E241 + 1;
      IDE_CODE'ELAB_BODY;
      E167 := E167 + 1;
   end adainit;

   procedure Ada_Main_Program;
   pragma Import (Ada, Ada_Main_Program, "_ada_ide");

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
   --   ./s-io.o
   --   ./s-maccod.o
   --   ./machcode.o
   --   ./s-parame.o
   --   ./s-crtl.o
   --   ./i-cstrea.o
   --   ./s-restri.o
   --   ./s-stoele.o
   --   ./s-stache.o
   --   ./s-strhas.o
   --   ./s-htable.o
   --   ./s-string.o
   --   ./s-traent.o
   --   ./s-unstyp.o
   --   ./s-wchcon.o
   --   ./s-wchjis.o
   --   ./s-wchcnv.o
   --   ./s-bituti.o
   --   ./s-bitfie.o
   --   ./s-conca2.o
   --   ./s-conca3.o
   --   ./s-conca4.o
   --   ./s-conca5.o
   --   ./s-conca6.o
   --   ./s-conca9.o
   --   ./s-traceb.o
   --   ./s-excdeb.o
   --   ./s-valllu.o
   --   ./s-vallli.o
   --   ./s-valuti.o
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
   --   ./s-os_lib.o
   --   ./s-secsta.o
   --   ./s-soliin.o
   --   ./s-soflin.o
   --   ./s-stalib.o
   --   ./s-trasym.o
   --   ./s-imgint.o
   --   ./a-except.o
   --   ./s-imguns.o
   --   ./s-dwalin.o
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
   --   ./s-osprim.o
   --   ./s-putima.o
   --   ./a-stream.o
   --   ./s-ficobl.o
   --   ./s-finroo.o
   --   ./a-finali.o
   --   ./s-fileio.o
   --   ./s-stausa.o
   --   ./s-stopoo.o
   --   ./s-finmas.o
   --   ./s-tasinf.o
   --   ./s-taspri.o
   --   ./s-intman.o
   --   ./a-calend.o
   --   ./a-caldel.o
   --   ./a-textio.o
   --   ./calendar.o
   --   ./s-direio.o
   --   ./s-pooglo.o
   --   ./s-sequio.o
   --   ./s-imgllli.o
   --   ./s-imglli.o
   --   ./s-tasdeb.o
   --   ./s-taprop.o
   --   ./s-taskin.o
   --   ./a-reatim.o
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
   --   ./ide_code.o
   --   ./ide.o
   --   -L./
   --   -L/home/vmo/Documents/ada83_git/ada-83-kalinda/build_x86_64_linux/
   --   -L../build_x86_64_linux/
   --   -L/usr/lib/gcc/x86_64-linux-gnu/13/adalib/
   --   -shared
   --   -lgnarl-13
   --   -lgnat-13
   --   -lrt
   --   -lpthread
   --   -ldl
--  END Object file/option list   

end ada_main;
