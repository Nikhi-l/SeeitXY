import { ChevronLeft, Camera, CheckCircle2 } from 'lucide-react';

interface MedicationLogsProps {
  onNavigate: (screen: string) => void;
}

interface LogEntry {
  id: string;
  medicationName: string;
  dosage: string;
  timestamp: string;
  date: string;
  photoId: string;
  verified: boolean;
}

export default function MedicationLogs({ onNavigate }: MedicationLogsProps) {
  const logs: LogEntry[] = [
    {
      id: '1',
      medicationName: 'Aspirin',
      dosage: '100mg',
      timestamp: '8:05 AM',
      date: 'Today',
      photoId: 'photo-1',
      verified: true,
    },
    {
      id: '2',
      medicationName: 'Vitamin D',
      dosage: '1000 IU',
      timestamp: '8:10 AM',
      date: 'Today',
      photoId: 'photo-2',
      verified: true,
    },
    {
      id: '3',
      medicationName: 'Blood Pressure Med',
      dosage: '5mg',
      timestamp: '2:05 PM',
      date: 'Yesterday',
      photoId: 'photo-3',
      verified: true,
    },
    {
      id: '4',
      medicationName: 'Aspirin',
      dosage: '100mg',
      timestamp: '8:07 PM',
      date: 'Yesterday',
      photoId: 'photo-4',
      verified: true,
    },
    {
      id: '5',
      medicationName: 'Vitamin D',
      dosage: '1000 IU',
      timestamp: '8:00 AM',
      date: 'Jan 11, 2026',
      photoId: 'photo-5',
      verified: true,
    },
  ];

  const groupedLogs = logs.reduce((acc, log) => {
    if (!acc[log.date]) {
      acc[log.date] = [];
    }
    acc[log.date].push(log);
    return acc;
  }, {} as Record<string, LogEntry[]>);

  return (
    <div className="min-h-screen bg-gray-50 p-6">
      {/* Header */}
      <div className="flex items-center gap-4 mb-8">
        <button onClick={() => onNavigate('medication-schedule')} className="text-gray-700 hover:text-gray-900">
          <ChevronLeft className="w-6 h-6" />
        </button>
        <h1 className="text-3xl font-bold text-gray-900">Medication Logs</h1>
      </div>

      {/* Info Card */}
      <div className="bg-purple-50 rounded-3xl p-5 mb-6 flex items-start gap-4">
        <div className="w-10 h-10 bg-purple-200 rounded-2xl flex items-center justify-center flex-shrink-0">
          <Camera className="w-5 h-5 text-purple-700" />
        </div>
        <div>
          <p className="text-gray-900 font-medium mb-1">Voice-Activated Logging</p>
          <p className="text-gray-600 text-sm">Photos are automatically captured by your smart glasses when you take medication</p>
        </div>
      </div>

      {/* Logs by Date */}
      <div className="space-y-6">
        {Object.entries(groupedLogs).map(([date, entries]) => (
          <div key={date}>
            <h2 className="text-lg font-semibold text-gray-700 mb-3">{date}</h2>
            <div className="space-y-3">
              {entries.map((log) => (
                <div key={log.id} className="bg-white rounded-3xl p-5 shadow-sm">
                  <div className="flex items-start gap-4">
                    {/* Photo Placeholder */}
                    <div className="w-20 h-20 bg-gray-100 rounded-2xl flex items-center justify-center flex-shrink-0">
                      <Camera className="w-8 h-8 text-gray-400" />
                    </div>

                    {/* Log Details */}
                    <div className="flex-1">
                      <div className="flex items-start justify-between mb-2">
                        <div>
                          <h3 className="font-semibold text-gray-900 text-lg">{log.medicationName}</h3>
                          <p className="text-gray-600">{log.dosage}</p>
                        </div>
                        {log.verified && (
                          <CheckCircle2 className="w-6 h-6 text-emerald-500" />
                        )}
                      </div>
                      <div className="flex items-center gap-2">
                        <span className="text-sm text-gray-500">{log.timestamp}</span>
                      </div>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}