/**
 * Apps Script helper for Twiki's food page.
 * Deploy as a Web App, then put the deployment URL in PHOTO_API_URL in am-thuc.html.
 * It returns only row numbers and in-cell image URLs from the selected food sheet.
 */
const FOOD_SHEET_ID = '1z2a9a9VTKSEv1TeS7whrejpmFvtdc09tBi6_gc9_9CY';
const FOOD_SHEET_GID = 0;

function doGet(e) {
  const callback = String((e && e.parameter && e.parameter.callback) || '');
  if (!/^__foodPhotos_[A-Za-z0-9_]+$/.test(callback)) {
    return ContentService.createTextOutput('Invalid callback').setMimeType(ContentService.MimeType.TEXT);
  }

  try {
    const spreadsheet = SpreadsheetApp.openById(FOOD_SHEET_ID);
    const sheet = spreadsheet.getSheetById(FOOD_SHEET_GID);
    if (!sheet) throw new Error('Không tìm thấy tab danh sách món ăn.');

    const range = sheet.getDataRange();
    const values = range.getValues();
    const formulas = range.getFormulas();
    const headerIndex = values.findIndex(row => row.some(cell => normalizeFoodHeader_(cell).includes('ten mon')));
    if (headerIndex < 0) throw new Error('Không tìm thấy cột Tên món.');

    const headers = values[headerIndex].map(normalizeFoodHeader_);
    const imageColumn = headers.findIndex(value => value.includes('hinh anh') || value.includes('anh'));
    if (imageColumn < 0) throw new Error('Không tìm thấy cột Hình ảnh.');

    const images = {};
    for (let index = headerIndex + 1; index < values.length; index++) {
      const imageCell = values[index][imageColumn];
      let imageUrl = '';
      if (imageCell && typeof imageCell.getContentUrl === 'function') {
        imageUrl = imageCell.getContentUrl();
      }
      if (!imageUrl) {
        const formula = String((formulas[index] || [])[imageColumn] || '');
        const match = formula.match(/(?:IMAGE|HYPERLINK)\s*\(\s*"(https?:\/\/[^"\s]+)/i);
        if (match) imageUrl = match[1];
      }
      if (imageUrl) images[index + 1] = imageUrl;
    }

    const body = callback + '(' + JSON.stringify(images) + ');';
    return ContentService.createTextOutput(body).setMimeType(ContentService.MimeType.JAVASCRIPT);
  } catch (error) {
    const body = callback + '(' + JSON.stringify({ error: String(error && error.message || error) }) + ');';
    return ContentService.createTextOutput(body).setMimeType(ContentService.MimeType.JAVASCRIPT);
  }
}

function normalizeFoodHeader_(value) {
  return String(value || '')
    .normalize('NFD').replace(/[\u0300-\u036f]/g, '')
    .replace(/đ/gi, 'd').toLowerCase().trim();
}
