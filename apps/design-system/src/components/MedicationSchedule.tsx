import { ChevronLeft, Clock, Calendar, History } from 'lucide-react';

interface MedicationScheduleProps {
  onNavigate: (screen: string) => void;
}

interface Medication {
  id: string;
  name: string;
  dosage: string;
  time: string;
  taken: boolean;
  color: string;
}

export default function MedicationSchedule({ onNavigate }: MedicationScheduleProps) {
  const todayMedications: Medication[] = [
    { id: '1', name: 'Aspirin', dosage: '100mg', time: '8:00 AM', taken: true, color: 'bg-blue-50' },
    { id: '2', name: 'Vitamin D', dosage: '1000 IU', time: '8:00 AM', taken: true, color: 'bg-amber-50' },
    { id: '3', name: 'Blood Pressure Med', dosage: '5mg', time: '2:00 PM', taken: false, color: 'bg-red-50' },
    { id: '4', name: 'Aspirin', dosage: '100mg', time: '8:00 PM', taken: false, color: 'bg-blue-50' },
  ];

  const upcomingMedications: Medication[] = [
    { id: '5', name: 'Weekly Vitamin', dosage: '50000 IU', time: 'Tomorrow 9:00 AM', taken: false, color: 'bg-green-50' },
  ];

  return (
    <div className="min-h-screen bg-gray-50 p-6">
      {/* Header */}
      <div className="flex items-center gap-4 mb-8">
        <button onClick={() => onNavigate('settings')} className="text-gray-700 hover:text-gray-900">
          <ChevronLeft className="w-6 h-6" />
        </button>
        <h1 className="text-3xl font-bold text-gray-900">Medications</h1>
      </div>

      {/* View Logs Button */}
      <button
        onClick={() => onNavigate('medication-logs')}
        className="w-full bg-purple-100 hover:bg-purple-200 transition-colors rounded-3xl p-6 mb-6 flex items-center justify-between"
      >
        <div className="flex items-center gap-4">
          <div className="w-12 h-12 bg-purple-200 rounded-2xl flex items-center justify-center">
            <History className="w-6 h-6 text-purple-700" />
          </div>
          <span className="font-medium text-gray-900">View Past Logs</span>
        </div>
        <svg width="24" height="24" viewBox="0 0 24 24" fill="none">
          <path d="M9 18L15 12L9 6" stroke="currentColor" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"/>
        </svg>
      </button>

      {/* Today's Schedule */}
      <div className="mb-6">
        <div className="flex items-center gap-2 mb-4">
          <Calendar className="w-5 h-5 text-gray-600" />
          <h2 className="text-xl font-semibold text-gray-900">Today's Schedule</h2>
        </div>
        
        <div className="space-y-3">
          {todayMedications.map((med) => (
            <div
              key={med.id}
              className={`${med.color} rounded-3xl p-5 ${med.taken ? 'opacity-60' : ''}`}
            >
              <div className="flex items-start justify-between mb-3">
                <div className="flex-1">
                  <h3 className="font-semibold text-gray-900 text-lg mb-1">{med.name}</h3>
                  <p className="text-gray-600">{med.dosage}</p>
                </div>
                {med.taken && (
                  <div className="w-6 h-6 bg-emerald-500 rounded-full flex items-center justify-center">
                    <svg width="16" height="16" viewBox="0 0 16 16" fill="none">
                      <path d="M3 8L6.5 11.5L13 5" stroke="white" strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"/>
                    </svg>
                  </div>
                )}
              </div>
              <div className="flex items-center gap-2 text-gray-600">
                <Clock className="w-4 h-4" />
                <span className="text-sm">{med.time}</span>
                {med.taken && <span className="text-sm text-emerald-600 ml-2">• Taken</span>}
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* Upcoming */}
      <div>
        <h2 className="text-xl font-semibold text-gray-900 mb-4">Upcoming</h2>
        <div className="space-y-3">
          {upcomingMedications.map((med) => (
            <div key={med.id} className={`${med.color} rounded-3xl p-5`}>
              <div className="flex items-start justify-between mb-3">
                <div className="flex-1">
                  <h3 className="font-semibold text-gray-900 text-lg mb-1">{med.name}</h3>
                  <p className="text-gray-600">{med.dosage}</p>
                </div>
              </div>
              <div className="flex items-center gap-2 text-gray-600">
                <Clock className="w-4 h-4" />
                <span className="text-sm">{med.time}</span>
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
