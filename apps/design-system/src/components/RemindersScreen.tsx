import { ChevronLeft, Bell, Calendar, Cake, Users, Sparkles } from 'lucide-react';

interface RemindersScreenProps {
  onNavigate: (screen: string) => void;
}

interface Reminder {
  id: string;
  title: string;
  time: string;
  date: string;
  type: 'medication' | 'event' | 'birthday' | 'festival';
  icon: 'bell' | 'calendar' | 'cake' | 'sparkles';
  color: string;
  completed?: boolean;
}

export default function RemindersScreen({ onNavigate }: RemindersScreenProps) {
  const todayReminders: Reminder[] = [
    {
      id: '1',
      title: 'Blood Pressure Med',
      time: '2:00 PM',
      date: 'Today',
      type: 'medication',
      icon: 'bell',
      color: 'bg-red-50',
    },
    {
      id: '2',
      title: 'Aspirin',
      time: '8:00 PM',
      date: 'Today',
      type: 'medication',
      icon: 'bell',
      color: 'bg-blue-50',
    },
  ];

  const upcomingEvents: Reminder[] = [
    {
      id: '3',
      title: "Sarah's Birthday",
      time: '6:00 PM',
      date: 'Tomorrow',
      type: 'birthday',
      icon: 'cake',
      color: 'bg-pink-50',
    },
    {
      id: '4',
      title: 'Family Dinner',
      time: '7:00 PM',
      date: 'Jan 14',
      type: 'event',
      icon: 'users',
      color: 'bg-green-50',
    },
    {
      id: '5',
      title: 'Makar Sankranti',
      time: 'All Day',
      date: 'Jan 14',
      type: 'festival',
      icon: 'sparkles',
      color: 'bg-orange-50',
    },
    {
      id: '6',
      title: 'Doctor Appointment',
      time: '10:00 AM',
      date: 'Jan 15',
      type: 'event',
      icon: 'calendar',
      color: 'bg-purple-50',
    },
  ];

  const getIcon = (iconName: string) => {
    switch (iconName) {
      case 'bell':
        return <Bell className="w-5 h-5" />;
      case 'calendar':
        return <Calendar className="w-5 h-5" />;
      case 'cake':
        return <Cake className="w-5 h-5" />;
      case 'sparkles':
        return <Sparkles className="w-5 h-5" />;
      default:
        return <Users className="w-5 h-5" />;
    }
  };

  const getIconColor = (color: string) => {
    if (color.includes('red')) return 'text-red-600';
    if (color.includes('blue')) return 'text-blue-600';
    if (color.includes('pink')) return 'text-pink-600';
    if (color.includes('green')) return 'text-green-600';
    if (color.includes('orange')) return 'text-orange-600';
    if (color.includes('purple')) return 'text-purple-600';
    return 'text-gray-600';
  };

  return (
    <div className="min-h-screen bg-gray-50 p-6">
      {/* Header */}
      <div className="flex items-center gap-4 mb-8">
        <button onClick={() => onNavigate('settings')} className="text-gray-700 hover:text-gray-900">
          <ChevronLeft className="w-6 h-6" />
        </button>
        <h1 className="text-3xl font-bold text-gray-900">Reminders</h1>
      </div>

      {/* Today Section */}
      <div className="mb-8">
        <h2 className="text-2xl font-semibold text-gray-900 mb-4">Today</h2>
        <div className="space-y-3">
          {todayReminders.map((reminder) => (
            <div key={reminder.id} className={`${reminder.color} rounded-3xl p-6`}>
              <div className="flex items-center gap-4">
                <div className={`w-12 h-12 ${reminder.color.replace('50', '100')} rounded-2xl flex items-center justify-center ${getIconColor(reminder.color)}`}>
                  {getIcon(reminder.icon)}
                </div>
                <div className="flex-1">
                  <h3 className="font-semibold text-gray-900 text-xl mb-1">{reminder.title}</h3>
                  <p className="text-gray-600 text-lg">{reminder.time}</p>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>

      {/* Upcoming Section */}
      <div>
        <h2 className="text-2xl font-semibold text-gray-900 mb-4">Upcoming</h2>
        <div className="space-y-3">
          {upcomingEvents.map((reminder) => (
            <div key={reminder.id} className={`${reminder.color} rounded-3xl p-6`}>
              <div className="flex items-center gap-4">
                <div className={`w-12 h-12 ${reminder.color.replace('50', '100')} rounded-2xl flex items-center justify-center ${getIconColor(reminder.color)}`}>
                  {getIcon(reminder.icon)}
                </div>
                <div className="flex-1">
                  <h3 className="font-semibold text-gray-900 text-xl mb-1">{reminder.title}</h3>
                  <div className="flex items-center gap-2 text-gray-600 text-lg">
                    <span>{reminder.date}</span>
                    {reminder.time !== 'All Day' && (
                      <>
                        <span>•</span>
                        <span>{reminder.time}</span>
                      </>
                    )}
                  </div>
                </div>
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
