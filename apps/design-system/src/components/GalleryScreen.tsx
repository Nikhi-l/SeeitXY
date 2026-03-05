import { ChevronLeft, Camera } from 'lucide-react';

interface GalleryScreenProps {
  onNavigate: (screen: string) => void;
}

interface GalleryItem {
  id: string;
  type: 'medication' | 'capture';
  timestamp: string;
  date: string;
  medicationName?: string;
}

export default function GalleryScreen({ onNavigate }: GalleryScreenProps) {
  const galleryItems: GalleryItem[] = [
    { id: '1', type: 'medication', timestamp: '8:05 AM', date: 'Today', medicationName: 'Aspirin' },
    { id: '2', type: 'medication', timestamp: '8:10 AM', date: 'Today', medicationName: 'Vitamin D' },
    { id: '3', type: 'capture', timestamp: '12:30 PM', date: 'Today' },
    { id: '4', type: 'medication', timestamp: '2:05 PM', date: 'Yesterday', medicationName: 'Blood Pressure' },
    { id: '5', type: 'medication', timestamp: '8:07 PM', date: 'Yesterday', medicationName: 'Aspirin' },
    { id: '6', type: 'capture', timestamp: '3:15 PM', date: 'Yesterday' },
    { id: '7', type: 'medication', timestamp: '8:00 AM', date: 'Jan 11', medicationName: 'Vitamin D' },
    { id: '8', type: 'capture', timestamp: '11:20 AM', date: 'Jan 11' },
    { id: '9', type: 'medication', timestamp: '2:00 PM', date: 'Jan 11', medicationName: 'Blood Pressure' },
  ];

  const groupedItems = galleryItems.reduce((acc, item) => {
    if (!acc[item.date]) {
      acc[item.date] = [];
    }
    acc[item.date].push(item);
    return acc;
  }, {} as Record<string, GalleryItem[]>);

  return (
    <div className="min-h-screen bg-gray-50 p-6">
      {/* Header */}
      <div className="flex items-center gap-4 mb-8">
        <button onClick={() => onNavigate('settings')} className="text-gray-700 hover:text-gray-900">
          <ChevronLeft className="w-6 h-6" />
        </button>
        <h1 className="text-3xl font-bold text-gray-900">Gallery</h1>
      </div>

      {/* Info Card */}
      <div className="bg-gradient-to-br from-purple-50 to-pink-50 rounded-3xl p-5 mb-6 flex items-start gap-4">
        <div className="w-10 h-10 bg-purple-200 rounded-2xl flex items-center justify-center flex-shrink-0">
          <Camera className="w-5 h-5 text-purple-700" />
        </div>
        <div>
          <p className="text-gray-900 font-medium mb-1">Smart Glasses Captures</p>
          <p className="text-gray-600 text-sm">All photos and videos captured through your smart glasses</p>
        </div>
      </div>

      {/* Gallery Grid by Date */}
      <div className="space-y-6">
        {Object.entries(groupedItems).map(([date, items]) => (
          <div key={date}>
            <h2 className="text-lg font-semibold text-gray-700 mb-3">{date}</h2>
            <div className="grid grid-cols-3 gap-3">
              {items.map((item) => (
                <div
                  key={item.id}
                  className="aspect-square bg-gradient-to-br from-gray-100 to-gray-200 rounded-2xl overflow-hidden relative group cursor-pointer hover:scale-105 transition-transform"
                >
                  {/* Placeholder for image */}
                  <div className="w-full h-full flex items-center justify-center">
                    <Camera className="w-8 h-8 text-gray-400" />
                  </div>
                  
                  {/* Overlay */}
                  <div className="absolute inset-0 bg-gradient-to-t from-black/70 via-transparent to-transparent opacity-0 group-hover:opacity-100 transition-opacity">
                    <div className="absolute bottom-0 left-0 right-0 p-3">
                      <p className="text-white text-xs font-medium">
                        {item.medicationName || 'Capture'}
                      </p>
                      <p className="text-white/70 text-xs">{item.timestamp}</p>
                    </div>
                  </div>

                  {/* Badge for medication photos */}
                  {item.type === 'medication' && (
                    <div className="absolute top-2 right-2 w-6 h-6 bg-purple-500 rounded-full flex items-center justify-center">
                      <svg width="12" height="12" viewBox="0 0 12 12" fill="none">
                        <rect x="2" y="5" width="8" height="2" fill="white"/>
                        <rect x="5" y="2" width="2" height="8" fill="white"/>
                      </svg>
                    </div>
                  )}
                </div>
              ))}
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}
