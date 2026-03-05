import { useState } from 'react';
import VoiceInterface from './components/VoiceInterface';
import SettingsScreen from './components/SettingsScreen';
import MedicationSchedule from './components/MedicationSchedule';
import MedicationLogs from './components/MedicationLogs';
import RemindersScreen from './components/RemindersScreen';
import GalleryScreen from './components/GalleryScreen';

type Screen = 'voice' | 'settings' | 'medication-schedule' | 'medication-logs' | 'reminders' | 'gallery';

export default function App() {
  const [currentScreen, setCurrentScreen] = useState<Screen>('voice');
  const [isConnected, setIsConnected] = useState(true);

  const renderScreen = () => {
    switch (currentScreen) {
      case 'voice':
        return <VoiceInterface onNavigate={setCurrentScreen} isConnected={isConnected} />;
      case 'settings':
        return <SettingsScreen onNavigate={setCurrentScreen} isConnected={isConnected} onDisconnect={() => setIsConnected(false)} />;
      case 'medication-schedule':
        return <MedicationSchedule onNavigate={setCurrentScreen} />;
      case 'medication-logs':
        return <MedicationLogs onNavigate={setCurrentScreen} />;
      case 'reminders':
        return <RemindersScreen onNavigate={setCurrentScreen} />;
      case 'gallery':
        return <GalleryScreen onNavigate={setCurrentScreen} />;
      default:
        return <VoiceInterface onNavigate={setCurrentScreen} isConnected={isConnected} />;
    }
  };

  return (
    <div className="min-h-screen bg-gray-50">
      {renderScreen()}
    </div>
  );
}