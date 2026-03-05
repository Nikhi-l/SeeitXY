import { Phone, Settings, MicOff } from 'lucide-react';
import { useState } from 'react';

interface VoiceInterfaceProps {
  onNavigate: (screen: string) => void;
  isConnected: boolean;
}

export default function VoiceInterface({ onNavigate, isConnected }: VoiceInterfaceProps) {
  const [isListening, setIsListening] = useState(false);
  const [isMuted, setIsMuted] = useState(false);

  const handleMute = () => {
    setIsMuted(!isMuted);
  };

  return (
    <div className="min-h-screen bg-gray-50 p-6 flex flex-col">
      {/* Header */}
      <div className="flex items-center justify-between mb-8">
        <div className="flex items-center gap-2 bg-white rounded-full px-4 py-2 shadow-sm">
          <span className="text-gray-800">Clara</span>
          <svg width="12" height="12" viewBox="0 0 12 12" fill="none" className="opacity-50">
            <path d="M3 4.5L6 7.5L9 4.5" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round"/>
          </svg>
        </div>
        <button 
          onClick={() => onNavigate('settings')}
          className="w-12 h-12 bg-white rounded-2xl shadow-sm flex items-center justify-center hover:bg-gray-100 transition-colors"
        >
          <Settings className="w-5 h-5 text-gray-700" />
        </button>
      </div>

      {/* Main Voice Button */}
      <div className="flex-1 flex items-center justify-center">
        <div className="relative flex items-center justify-center">
          {/* Liquid glass effect layers */}
          <div className={`absolute w-80 h-80 rounded-full transition-all duration-1000 ${
            isListening 
              ? 'bg-gradient-to-br from-blue-200/20 via-purple-200/20 to-pink-200/20 blur-2xl animate-pulse' 
              : 'bg-gradient-to-br from-gray-200/30 via-gray-100/20 to-gray-200/30 blur-xl'
          }`}></div>
          <div className={`absolute w-64 h-64 rounded-full transition-all duration-700 ${
            isListening 
              ? 'bg-gradient-to-tl from-purple-300/30 via-blue-300/30 to-cyan-300/30 blur-xl animate-pulse' 
              : 'bg-gradient-to-tl from-gray-200/40 via-gray-100/30 to-gray-200/40 blur-lg'
          }`}></div>
          <div className={`absolute w-48 h-48 rounded-full transition-all duration-500 ${
            isListening 
              ? 'bg-gradient-to-r from-cyan-200/40 via-blue-200/40 to-purple-200/40 blur-lg' 
              : 'bg-gradient-to-r from-gray-200/50 via-gray-100/40 to-gray-200/50'
          }`}></div>
          
          {/* Main button with glass morphism */}
          <button
            onClick={() => setIsListening(!isListening)}
            className={`relative w-32 h-32 rounded-full backdrop-blur-xl bg-white/80 shadow-2xl flex items-center justify-center transition-all hover:scale-105 border border-white/20 ${
              isListening ? 'ring-4 ring-blue-400/30 shadow-blue-500/20' : ''
            }`}
            style={{
              boxShadow: isListening 
                ? '0 20px 60px rgba(59, 130, 246, 0.3), 0 0 40px rgba(139, 92, 246, 0.2), inset 0 1px 0 rgba(255, 255, 255, 0.5)'
                : '0 10px 40px rgba(0, 0, 0, 0.1), inset 0 1px 0 rgba(255, 255, 255, 0.5)'
            }}
          >
            <div className={`w-6 h-6 rounded-full transition-all ${
              isListening ? 'bg-black animate-pulse' : 'bg-black'
            }`}></div>
          </button>
        </div>
      </div>

      {/* Mute Button - appears when listening */}
      {isListening && (
        <div className="flex items-center justify-center mb-4 animate-in fade-in slide-in-from-bottom-4 duration-300">
          <button
            onClick={handleMute}
            className={`px-6 py-3 rounded-full flex items-center gap-2 transition-all ${
              isMuted 
                ? 'bg-red-500 text-white shadow-lg shadow-red-500/30' 
                : 'bg-white text-gray-700 shadow-lg hover:bg-gray-50'
            }`}
          >
            <MicOff className="w-5 h-5" />
            <span className="font-medium">{isMuted ? 'Muted' : 'Mute'}</span>
          </button>
        </div>
      )}

      <div className="text-center mb-8">
        <p className="text-gray-500 text-lg">{isListening ? 'Listening...' : 'Tap to speak'}</p>
      </div>

      {/* Connected Status */}
      <div className="flex items-center justify-center">
        <div className="flex items-center gap-2 bg-white rounded-full px-6 py-3 shadow-sm">
          <div className={`w-2 h-2 rounded-full ${isConnected ? 'bg-emerald-500' : 'bg-gray-400'}`}></div>
          <span className="text-gray-700">{isConnected ? 'Connected' : 'Disconnected'}</span>
        </div>
      </div>
    </div>
  );
}