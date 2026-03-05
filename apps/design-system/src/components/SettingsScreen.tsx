import { Camera, Battery, Mic, Image, ChevronLeft, Bell, Pill, WifiOff, HelpCircle } from 'lucide-react';

interface SettingsScreenProps {
  onNavigate: (screen: string) => void;
  isConnected: boolean;
  onDisconnect: () => void;
}

export default function SettingsScreen({ onNavigate, isConnected, onDisconnect }: SettingsScreenProps) {
  return (
    <div className="min-h-screen bg-gray-50 p-6 flex flex-col">
      {/* Header */}
      <div className="mb-8">
        <div className="flex items-center gap-2 mb-2">
          <div className="w-2 h-2 rounded-full bg-emerald-500"></div>
          <span className="text-gray-600 text-sm">Connected</span>
        </div>
        <div className="flex items-center gap-4">
          <button onClick={() => onNavigate('voice')} className="text-gray-700 hover:text-gray-900">
            <ChevronLeft className="w-6 h-6" />
          </button>
          <h1 className="text-3xl font-bold text-gray-900">Settings</h1>
        </div>
      </div>

      {/* Settings Grid - packed to fill the space */}
      <div className="grid grid-cols-2 gap-4 auto-rows-min">
        {/* Gallery with Preview - Tall */}
        <div 
          onClick={() => onNavigate('gallery')}
          className="row-span-2 bg-gradient-to-br from-indigo-500 to-purple-600 rounded-3xl overflow-hidden cursor-pointer hover:from-indigo-600 hover:to-purple-700 transition-colors relative"
        >
          {/* Image Grid - fills most of the space */}
          <div className="grid grid-cols-2 grid-rows-3 h-full">
            <div className="bg-white/20 backdrop-blur-sm flex items-center justify-center border-r border-b border-white/10">
              <Camera className="w-6 h-6 text-white/60" />
            </div>
            <div className="bg-white/25 backdrop-blur-sm flex items-center justify-center border-b border-white/10">
              <Camera className="w-6 h-6 text-white/60" />
            </div>
            <div className="bg-white/30 backdrop-blur-sm flex items-center justify-center border-r border-b border-white/10">
              <Camera className="w-6 h-6 text-white/60" />
            </div>
            <div className="bg-white/20 backdrop-blur-sm flex items-center justify-center border-b border-white/10">
              <Camera className="w-6 h-6 text-white/60" />
            </div>
            <div className="bg-white/25 backdrop-blur-sm flex items-center justify-center border-r border-white/10">
              <Camera className="w-6 h-6 text-white/60" />
            </div>
            <div className="bg-white/30 backdrop-blur-sm flex items-center justify-center">
              <Camera className="w-6 h-6 text-white/60" />
            </div>
          </div>
          
          {/* Label at bottom */}
          <div className="absolute bottom-0 left-0 right-0 bg-gradient-to-t from-black/60 to-transparent p-4">
            <p className="font-medium text-white text-lg">Gallery</p>
          </div>
        </div>

        {/* Battery */}
        <div className="bg-gradient-to-br from-amber-50 to-orange-50 rounded-3xl p-6 shadow-sm">
          <div className="w-12 h-12 bg-amber-100 rounded-2xl flex items-center justify-center mb-3">
            <Battery className="w-6 h-6 text-amber-700" />
          </div>
          <p className="text-gray-500 text-sm">Battery</p>
          <p className="text-2xl font-bold text-gray-900">50%</p>
        </div>

        {/* Record Audio */}
        <div className="bg-gradient-to-br from-blue-50 to-cyan-50 rounded-3xl p-6 shadow-sm">
          <div className="w-12 h-12 bg-blue-100 rounded-2xl flex items-center justify-center mb-3">
            <Mic className="w-6 h-6 text-blue-700" />
          </div>
          <p className="font-medium text-gray-900">Record Audio</p>
        </div>

        {/* Instant Capture - Wide */}
        <div className="col-span-2 bg-gradient-to-br from-gray-900 to-gray-800 rounded-3xl p-6 shadow-sm">
          <div className="flex items-center gap-4">
            <div className="w-12 h-12 bg-white/20 rounded-2xl flex items-center justify-center">
              <Camera className="w-6 h-6 text-white" />
            </div>
            <p className="font-medium text-white text-lg">Instant Capture</p>
          </div>
        </div>

        {/* Medications */}
        <div 
          onClick={() => onNavigate('medication-schedule')}
          className="bg-gradient-to-br from-purple-100 to-violet-100 rounded-3xl p-6 cursor-pointer hover:from-purple-200 hover:to-violet-200 transition-colors"
        >
          <div className="w-12 h-12 bg-purple-200 rounded-2xl flex items-center justify-center mb-3">
            <Pill className="w-6 h-6 text-purple-700" />
          </div>
          <p className="font-medium text-gray-900">Medications</p>
        </div>

        {/* Reminders */}
        <div 
          onClick={() => onNavigate('reminders')}
          className="bg-gradient-to-br from-emerald-50 to-teal-50 rounded-3xl p-6 cursor-pointer hover:from-emerald-100 hover:to-teal-100 transition-colors"
        >
          <div className="w-12 h-12 bg-emerald-100 rounded-2xl flex items-center justify-center mb-3">
            <Bell className="w-6 h-6 text-emerald-700" />
          </div>
          <p className="font-medium text-gray-900">Reminders</p>
        </div>

        {/* Disconnect */}
        <div 
          onClick={onDisconnect}
          className="bg-gradient-to-br from-red-50 to-rose-50 rounded-3xl p-6 cursor-pointer hover:from-red-100 hover:to-rose-100 transition-colors"
        >
          <div className="w-12 h-12 bg-red-100 rounded-2xl flex items-center justify-center mb-3">
            <WifiOff className="w-6 h-6 text-red-600" />
          </div>
          <p className="font-medium text-gray-900">Disconnect</p>
        </div>

        {/* About */}
        <div className="bg-gradient-to-br from-slate-50 to-gray-100 rounded-3xl p-6 shadow-sm">
          <div className="w-12 h-12 bg-slate-100 rounded-2xl flex items-center justify-center mb-3">
            <HelpCircle className="w-6 h-6 text-slate-700" />
          </div>
          <p className="font-medium text-gray-900">About</p>
        </div>
      </div>
    </div>
  );
}