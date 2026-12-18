classdef SPM_SubsystemEnum < Simulink.IntEnumType
    % SPM_SUBSYSTEMENUM Enumerasi batas subsistem pada arsitektur fisik.
    enumeration
        SYS(1)
        S1_Edge(2)
        S2_Cloud(3)
        EXT(4)
    end
end
