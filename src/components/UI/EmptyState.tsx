import React from 'react';
import { LucideProps } from 'lucide-react';

interface EmptyStateProps {
  Icon: React.ComponentType<LucideProps>;
  title: string;
  message: string;
}

const EmptyState: React.FC<EmptyStateProps> = ({ Icon, title, message }) => {
  return (
    <div className="text-center py-16">
      <Icon className="mx-auto h-12 w-12 text-gray-500" />
      <h3 className="mt-4 text-lg font-semibold text-white">{title}</h3>
      <p className="mt-2 text-sm text-gray-400">{message}</p>
    </div>
  );
};

export default EmptyState;
