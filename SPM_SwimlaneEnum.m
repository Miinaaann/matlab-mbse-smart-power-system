classdef SPM_SwimlaneEnum < Simulink.IntEnumType
    % SPM_SWIMLANEENUM Enumerasi 4 jalur proses fungsional Kossiakoff (SPM_Functional.slx).
    enumeration
        SL_1_AkuisisiProteksi(1)
        SL_2_PengolahanPenyajianLokal(2)
        SL_3_TataKelolaLayananTerpusat(3)
        SL_4_KomisioningDiagnostik(4)
        SL_All(5)
    end
end
