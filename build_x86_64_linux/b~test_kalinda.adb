pragma Warnings (Off);
pragma Ada_95;
pragma Source_File_Name (ada_main, Spec_File_Name => "b~test_kalinda.ads");
pragma Source_File_Name (ada_main, Body_File_Name => "b~test_kalinda.adb");
pragma Suppress (Overflow_Check);

with System.Restrictions;
with Ada.Exceptions;

package body ada_main is

   E083 : Short_Integer; pragma Import (Ada, E083, "system__os_lib_E");
   E010 : Short_Integer; pragma Import (Ada, E010, "ada__exceptions_E");
   E015 : Short_Integer; pragma Import (Ada, E015, "system__soft_links_E");
   E027 : Short_Integer; pragma Import (Ada, E027, "system__exception_table_E");
   E050 : Short_Integer; pragma Import (Ada, E050, "ada__containers_E");
   E078 : Short_Integer; pragma Import (Ada, E078, "ada__io_exceptions_E");
   E034 : Short_Integer; pragma Import (Ada, E034, "ada__numerics_E");
   E065 : Short_Integer; pragma Import (Ada, E065, "ada__strings_E");
   E067 : Short_Integer; pragma Import (Ada, E067, "ada__strings__maps_E");
   E070 : Short_Integer; pragma Import (Ada, E070, "ada__strings__maps__constants_E");
   E055 : Short_Integer; pragma Import (Ada, E055, "interfaces__c_E");
   E028 : Short_Integer; pragma Import (Ada, E028, "system__exceptions_E");
   E092 : Short_Integer; pragma Import (Ada, E092, "system__object_reader_E");
   E060 : Short_Integer; pragma Import (Ada, E060, "system__dwarf_lines_E");
   E023 : Short_Integer; pragma Import (Ada, E023, "system__soft_links__initialize_E");
   E049 : Short_Integer; pragma Import (Ada, E049, "system__traceback__symbolic_E");
   E033 : Short_Integer; pragma Import (Ada, E033, "system__img_int_E");
   E073 : Short_Integer; pragma Import (Ada, E073, "system__img_uns_E");
   E110 : Short_Integer; pragma Import (Ada, E110, "ada__strings__utf_encoding_E");
   E118 : Short_Integer; pragma Import (Ada, E118, "ada__tags_E");
   E108 : Short_Integer; pragma Import (Ada, E108, "ada__strings__text_buffers_E");
   E140 : Short_Integer; pragma Import (Ada, E140, "ada__streams_E");
   E152 : Short_Integer; pragma Import (Ada, E152, "system__file_control_block_E");
   E151 : Short_Integer; pragma Import (Ada, E151, "system__finalization_root_E");
   E149 : Short_Integer; pragma Import (Ada, E149, "ada__finalization_E");
   E148 : Short_Integer; pragma Import (Ada, E148, "system__file_io_E");
   E157 : Short_Integer; pragma Import (Ada, E157, "system__storage_pools_E");
   E155 : Short_Integer; pragma Import (Ada, E155, "system__finalization_masters_E");
   E195 : Short_Integer; pragma Import (Ada, E195, "system__task_info_E");
   E007 : Short_Integer; pragma Import (Ada, E007, "ada__calendar_E");
   E005 : Short_Integer; pragma Import (Ada, E005, "ada__calendar__delays_E");
   E138 : Short_Integer; pragma Import (Ada, E138, "ada__text_io_E");
   E168 : Short_Integer; pragma Import (Ada, E168, "system__direct_io_E");
   E159 : Short_Integer; pragma Import (Ada, E159, "system__pool_global_E");
   E206 : Short_Integer; pragma Import (Ada, E206, "system__sequential_io_E");
   E132 : Short_Integer; pragma Import (Ada, E132, "system__img_llli_E");
   E200 : Short_Integer; pragma Import (Ada, E200, "system__img_lli_E");
   E189 : Short_Integer; pragma Import (Ada, E189, "system__task_primitives__operations_E");
   E180 : Short_Integer; pragma Import (Ada, E180, "ada__real_time_E");
   E214 : Short_Integer; pragma Import (Ada, E214, "system__tasking__initialization_E");
   E224 : Short_Integer; pragma Import (Ada, E224, "system__tasking__protected_objects_E");
   E226 : Short_Integer; pragma Import (Ada, E226, "system__tasking__protected_objects__entries_E");
   E222 : Short_Integer; pragma Import (Ada, E222, "system__tasking__queuing_E");
   E208 : Short_Integer; pragma Import (Ada, E208, "system__tasking__stages_E");
   E129 : Short_Integer; pragma Import (Ada, E129, "types_E");
   E127 : Short_Integer; pragma Import (Ada, E127, "dependances_machine_E");
   E126 : Short_Integer; pragma Import (Ada, E126, "memory_E");
   E124 : Short_Integer; pragma Import (Ada, E124, "asm_code_E");
   E163 : Short_Integer; pragma Import (Ada, E163, "kalinda_E");
   E166 : Short_Integer; pragma Import (Ada, E166, "floppy_drvr_E");
   E176 : Short_Integer; pragma Import (Ada, E176, "keyboard_drvr_E");
   E178 : Short_Integer; pragma Import (Ada, E178, "mouse_drvr_E");
   E171 : Short_Integer; pragma Import (Ada, E171, "video_drvr_E");
   E169 : Short_Integer; pragma Import (Ada, E169, "globales_E");

   Sec_Default_Sized_Stacks : array (1 .. 1) of aliased System.Secondary_Stack.SS_Stack (System.Parameters.Runtime_Default_Sec_Stack_Size);

   Local_Priority_Specific_Dispatching : constant String := "";
   Local_Interrupt_States : constant String := "";

   Is_Elaborated : Boolean := False;

   procedure finalize_library is
   begin
      E226 := E226 - 1;
      declare
         procedure F1;
         pragma Import (Ada, F1, "system__tasking__protected_objects__entries__finalize_spec");
      begin
         F1;
      end;
      E206 := E206 - 1;
      declare
         procedure F2;
         pragma Import (Ada, F2, "system__sequential_io__finalize_spec");
      begin
         F2;
      end;
      E159 := E159 - 1;
      declare
         procedure F3;
         pragma Import (Ada, F3, "system__pool_global__finalize_spec");
      begin
         F3;
      end;
      E168 := E168 - 1;
      declare
         procedure F4;
         pragma Import (Ada, F4, "system__direct_io__finalize_spec");
      begin
         F4;
      end;
      E138 := E138 - 1;
      declare
         procedure F5;
         pragma Import (Ada, F5, "ada__text_io__finalize_spec");
      begin
         F5;
      end;
      E155 := E155 - 1;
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
         E148 := E148 - 1;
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
           True, False, True, False, False, False, True, False, 
           False, False, False, False, False, False, False, False, 
           False, True, False, True, True, True, False, False, 
           True, False, True, True, True, False, True, True, 
           False, True, True, True, True, False, False, False, 
           False, False, False, False, False, False, False, False, 
           True, False, False, False),
         Count => (0, 0, 0, 0, 0, 0, 1, 0, 0, 0),
         Unknown => (False, False, False, False, False, False, False, False, False, False));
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
      E027 := E027 + 1;
      Ada.Containers'Elab_Spec;
      E050 := E050 + 1;
      Ada.Io_Exceptions'Elab_Spec;
      E078 := E078 + 1;
      Ada.Numerics'Elab_Spec;
      E034 := E034 + 1;
      Ada.Strings'Elab_Spec;
      E065 := E065 + 1;
      Ada.Strings.Maps'Elab_Spec;
      E067 := E067 + 1;
      Ada.Strings.Maps.Constants'Elab_Spec;
      E070 := E070 + 1;
      Interfaces.C'Elab_Spec;
      E055 := E055 + 1;
      System.Exceptions'Elab_Spec;
      E028 := E028 + 1;
      System.Object_Reader'Elab_Spec;
      E092 := E092 + 1;
      System.Dwarf_Lines'Elab_Spec;
      System.Os_Lib'Elab_Body;
      E083 := E083 + 1;
      System.Soft_Links.Initialize'Elab_Body;
      E023 := E023 + 1;
      E015 := E015 + 1;
      System.Traceback.Symbolic'Elab_Body;
      E049 := E049 + 1;
      System.Img_Int'Elab_Spec;
      E033 := E033 + 1;
      E010 := E010 + 1;
      System.Img_Uns'Elab_Spec;
      E073 := E073 + 1;
      E060 := E060 + 1;
      Ada.Strings.Utf_Encoding'Elab_Spec;
      E110 := E110 + 1;
      Ada.Tags'Elab_Spec;
      Ada.Tags'Elab_Body;
      E118 := E118 + 1;
      Ada.Strings.Text_Buffers'Elab_Spec;
      E108 := E108 + 1;
      Ada.Streams'Elab_Spec;
      E140 := E140 + 1;
      System.File_Control_Block'Elab_Spec;
      E152 := E152 + 1;
      System.Finalization_Root'Elab_Spec;
      E151 := E151 + 1;
      Ada.Finalization'Elab_Spec;
      E149 := E149 + 1;
      System.File_Io'Elab_Body;
      E148 := E148 + 1;
      System.Storage_Pools'Elab_Spec;
      E157 := E157 + 1;
      System.Finalization_Masters'Elab_Spec;
      System.Finalization_Masters'Elab_Body;
      E155 := E155 + 1;
      System.Task_Info'Elab_Spec;
      E195 := E195 + 1;
      Ada.Calendar'Elab_Spec;
      Ada.Calendar'Elab_Body;
      E007 := E007 + 1;
      Ada.Calendar.Delays'Elab_Body;
      E005 := E005 + 1;
      Ada.Text_Io'Elab_Spec;
      Ada.Text_Io'Elab_Body;
      E138 := E138 + 1;
      System.Direct_Io'Elab_Spec;
      E168 := E168 + 1;
      System.Pool_Global'Elab_Spec;
      E159 := E159 + 1;
      System.Sequential_Io'Elab_Spec;
      E206 := E206 + 1;
      System.Img_Llli'Elab_Spec;
      E132 := E132 + 1;
      System.Img_Lli'Elab_Spec;
      E200 := E200 + 1;
      System.Task_Primitives.Operations'Elab_Body;
      E189 := E189 + 1;
      Ada.Real_Time'Elab_Spec;
      Ada.Real_Time'Elab_Body;
      E180 := E180 + 1;
      System.Tasking.Initialization'Elab_Body;
      E214 := E214 + 1;
      System.Tasking.Protected_Objects'Elab_Body;
      E224 := E224 + 1;
      System.Tasking.Protected_Objects.Entries'Elab_Spec;
      E226 := E226 + 1;
      System.Tasking.Queuing'Elab_Body;
      E222 := E222 + 1;
      System.Tasking.Stages'Elab_Body;
      E208 := E208 + 1;
      TYPES'ELAB_BODY;
      E129 := E129 + 1;
      DEPENDANCES_MACHINE'ELAB_SPEC;
      E127 := E127 + 1;
      MEMORY'ELAB_SPEC;
      MEMORY'ELAB_BODY;
      E126 := E126 + 1;
      E124 := E124 + 1;
      KALINDA'ELAB_SPEC;
      FLOPPY_DRVR'ELAB_BODY;
      E166 := E166 + 1;
      E176 := E176 + 1;
      VIDEO_DRVR'ELAB_BODY;
      E171 := E171 + 1;
      GLOBALES'ELAB_SPEC;
      E169 := E169 + 1;
      KALINDA'ELAB_BODY;
      E163 := E163 + 1;
      MOUSE_DRVR'ELAB_BODY;
      E178 := E178 + 1;
   end adainit;

   procedure Ada_Main_Program;
   pragma Import (Ada, Ada_Main_Program, "_ada_test_kalinda");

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
   --   ./dispatch.o
   --   ./types.o
   --   ./dependances_machine.o
   --   ./memory.o
   --   ./asm_code.o
   --   ./floppy_drvr.o
   --   ./keyboard_drvr.o
   --   ./video_drvr.o
   --   ./globales.o
   --   ./kalinda.o
   --   ./mouse_drvr.o
   --   ./test_kalinda.o
   --   -L./
   --   -L/home/vmo/Documents/ada83_git/Ada-83-Kalinda/build_linux/
   --   -L/usr/lib/gcc/x86_64-linux-gnu/13/adalib/
   --   -shared
   --   -lgnarl-13
   --   -lgnat-13
   --   -lrt
   --   -lpthread
   --   -ldl
--  END Object file/option list   

end ada_main;
