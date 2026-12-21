export type DtcStatus = 'active' | 'pending' | 'history' | 'permanent' | 'unknown';
export type ReportStatus =
  | 'insufficient_data'
  | 'possible_faults'
  | 'confirmed_fault'
  | 'urgent_inspection';

export interface DiagnosticInput {
  dtcs: Array<{ code: string; status: DtcStatus }>;
  symptoms: string[];
  rpmSignal?: 'normal' | 'missing' | 'erratic' | 'not_provided';
  oilWarningWhileRunning?: boolean;
  severeMechanicalKnock?: boolean;
}

export function initialSafetyGate(input: DiagnosticInput): ReportStatus | null {
  if (input.oilWarningWhileRunning || input.severeMechanicalKnock) {
    return 'urgent_inspection';
  }
  return null;
}

export function analyzeP0335(input: DiagnosticInput) {
  const hasP0335 = input.dtcs.some(
    d => d.code === 'P0335' && d.status === 'active'
  );

  const urgent = initialSafetyGate(input);
  if (urgent) {
    return {
      status: urgent,
      candidates: [],
      messageAr:
        'توجد علامة تستدعي إيقاف التشغيل بأمان وطلب فحص فني. لا تواصل القيادة بغرض استكمال التشخيص.'
    };
  }

  if (!hasP0335) {
    return {
      status: 'insufficient_data' as const,
      candidates: [],
      messageAr: 'لا يوجد كود P0335 حالي ضمن البيانات المدخلة.'
    };
  }

  return {
    status: 'possible_faults' as const,
    candidates: [
      {
        titleAr: 'خلل في دائرة حساس موضع عمود الكرنك',
        confidenceBand: 'medium' as const,
        confirmationRequired: true,
        tests: [
          'فحص الفيش والأسلاك وفق مخطط المصنع المطابق لرقم الهيكل',
          'فحص إشارة الحساس بجهاز مناسب',
          'مراجعة قراءة RPM أثناء التدوير وبيانات Freeze Frame'
        ]
      }
    ],
    messageAr:
      'الكود يشير إلى دائرة حساس الكرنك، لكنه لا يثبت تلف الحساس نفسه. يلزم فحص الدائرة والإشارة قبل استبدال أي قطعة.'
  };
}
