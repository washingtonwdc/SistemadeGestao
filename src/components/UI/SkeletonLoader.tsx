import React from 'react';

interface SkeletonLoaderProps {
  className?: string;
}

const SkeletonLoader: React.FC<SkeletonLoaderProps> = ({ className = 'h-4' }) => {
  return (
    <div className={`bg-gray-700 rounded animate-pulse ${className}`}></div>
  );
};

export const SkeletonCard: React.FC = () => (
  <div className="bg-gray-800 rounded-xl p-6 border border-gray-700">
    <div className="flex items-center justify-between">
      <div>
        <SkeletonLoader className="h-4 w-24 mb-3" />
        <SkeletonLoader className="h-8 w-16 mb-2" />
        <SkeletonLoader className="h-3 w-20" />
      </div>
      <SkeletonLoader className="h-12 w-12 rounded-lg" />
    </div>
  </div>
);

export const SkeletonList: React.FC = () => (
  <div className="space-y-3">
    {[...Array(3)].map((_, i) => (
      <div key={i} className="bg-gray-700 rounded-lg p-4">
        <div className="flex items-center justify-between mb-2">
          <SkeletonLoader className="h-5 w-32" />
          <SkeletonLoader className="h-5 w-20" />
        </div>
        <SkeletonLoader className="h-3 w-48" />
      </div>
    ))}
  </div>
);

export default SkeletonLoader;
