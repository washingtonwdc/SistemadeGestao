import jsPDF from 'jspdf';
import html2canvas from 'html2canvas';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';

/**
 * Converte um array de objetos para uma string CSV e dispara o download.
 * @param data Array de dados a serem convertidos.
 * @param filename Nome do arquivo CSV a ser gerado.
 */
export const exportToCSV = (data: any[], filename: string) => {
  if (data.length === 0) {
    alert('Não há dados para exportar.');
    return;
  }

  // Extrai cabeçalhos de forma mais robusta, pegando chaves de objetos aninhados
  const getHeaders = (sample: any) => {
    const headers = new Set<string>();
    Object.keys(sample).forEach(key => {
      if (typeof sample[key] === 'object' && sample[key] !== null) {
        Object.keys(sample[key]).forEach(subKey => {
          headers.add(`${key}_${subKey}`);
        });
      } else {
        headers.add(key);
      }
    });
    return Array.from(headers);
  };

  const headers = getHeaders(data[0]);

  const csvRows = [
    headers.join(','), // linha de cabeçalho
    ...data.map(row => {
      return headers.map(header => {
        const [mainKey, subKey] = header.split('_');
        let value = row[mainKey];
        if (subKey && typeof value === 'object' && value !== null) {
          value = value[subKey];
        }
        
        // Formata datas
        if (header.includes('data') || header.includes('created_at')) {
          try {
            value = format(new Date(value), 'dd/MM/yyyy HH:mm:ss', { locale: ptBR });
          } catch (e) {
            // Ignora se não for uma data válida
          }
        }

        const stringValue = String(value === null || value === undefined ? '' : value);
        // Escapa aspas e envolve em aspas se contiver vírgula ou quebra de linha
        if (stringValue.includes(',') || stringValue.includes('\n') || stringValue.includes('"')) {
          return `"${stringValue.replace(/"/g, '""')}"`;
        }
        return stringValue;
      }).join(',');
    })
  ];

  const csvString = csvRows.join('\n');
  const blob = new Blob([`\uFEFF${csvString}`], { type: 'text/csv;charset=utf-8;' }); // Adiciona BOM para Excel
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = `${filename}.csv`;
  document.body.appendChild(a);
  a.click();
  document.body.removeChild(a);
  URL.revokeObjectURL(url);
};


/**
 * Captura um elemento HTML, converte para canvas e depois para PDF, e dispara o download.
 * @param elementId ID do elemento HTML a ser capturado.
 * @param filename Nome do arquivo PDF a ser gerado.
 */
export const exportToPDF = (elementId: string, filename: string) => {
  const input = document.getElementById(elementId);
  if (!input) {
    alert('Elemento para exportação não encontrado.');
    return;
  }

  // Mostra o elemento temporariamente se estiver escondido
  const originalDisplay = input.style.display;
  input.style.display = 'block';

  html2canvas(input, {
    scale: 2, // Aumenta a resolução da captura
    useCORS: true,
    backgroundColor: '#1e293b' // Cor de fundo do canvas
  }).then(canvas => {
    const imgData = canvas.toDataURL('image/png');
    const pdf = new jsPDF('p', 'mm', 'a4');
    const pdfWidth = pdf.internal.pageSize.getWidth();
    const pdfHeight = pdf.internal.pageSize.getHeight();
    const canvasWidth = canvas.width;
    const canvasHeight = canvas.height;
    const ratio = canvasWidth / canvasHeight;
    
    let width = pdfWidth - 20; // Margem de 10mm de cada lado
    let height = width / ratio;

    if (height > pdfHeight - 20) {
      height = pdfHeight - 20;
      width = height * ratio;
    }

    const x = (pdfWidth - width) / 2;
    const y = 10;

    pdf.addImage(imgData, 'PNG', x, y, width, height);
    pdf.save(`${filename}.pdf`);

    // Esconde o elemento novamente
    input.style.display = originalDisplay;
  });
};
