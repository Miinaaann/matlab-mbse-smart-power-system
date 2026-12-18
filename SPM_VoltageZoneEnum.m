classdef SPM_VoltageZoneEnum < Simulink.IntEnumType
    % SPM_VOLTAGEZONEENUM Enumerasi zona tegangan & batas isolasi dielektrik (PBD-02).
    enumeration
        HV_220VAC(1)
        IsolationBarrier(2)
        LV_3V3_5V(3)
        Embedded_RTOS(4)
        Cloud_VPS(5)
        System_Boundary(6)
        External_Zone(7)
    end
end
