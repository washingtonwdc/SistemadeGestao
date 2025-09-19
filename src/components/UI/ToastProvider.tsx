import React from 'react';
import { Toaster } from 'react-hot-toast';

const ToastProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  return (
    <>
      {children}
      <Toaster
        position="top-right"
        reverseOrder={false}
        toastOptions={{
          style: {
            background: '#334155', // gray-700
            color: '#f8fafc', // gray-50
            border: '1px solid #475569', // gray-600
          },
          success: {
            iconTheme: {
              primary: '#22c55e', // green-500
              secondary: '#f8fafc',
            },
          },
          error: {
            iconTheme: {
              primary: '#ef4444', // red-500
              secondary: '#f8fafc',
            },
          },
        }}
      />
    </>
  );
};

export default ToastProvider;
