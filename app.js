const SWIPE_THRESHOLD = 100;

const fileInput = document.getElementById('file-input');
const btnPickFiles = document.getElementById('btn-pick-files');
const statusMessage = document.getElementById('status-message');
const appSection = document.getElementById('app-section');
const progressEl = document.getElementById('progress');
const card = document.getElementById('card');
const cardImage = document.getElementById('card-image');
const cardStack = document.getElementById('card-stack');
const stampKeep = document.getElementById('stamp-keep');
const stampReject = document.getElementById('stamp-reject');
const hintsEl = document.getElementById('hints');
const summaryEl = document.getElementById('summary');
const actionButtons = document.getElementById('action-buttons');
const btnKeep = document.getElementById('btn-keep');
const btnReject = document.getElementById('btn-reject');
const debugNav = document.getElementById('debug-nav');
const btnPrev = document.getElementById('btn-prev');
const btnNext = document.getElementById('btn-next');

let images = [];
let keptImages = [];
let rejectedImages = [];
let currentIndex = 0;
let canDeleteFromDisk = false;

let isDragging = false;
let isTransitioning = false;
let startX = 0;
let offsetX = 0;

const imagePickerTypes = [{
  description: 'Images',
  accept: {
    'image/*': ['.png', '.jpg', '.jpeg', '.gif', '.webp', '.bmp', '.svg'],
  },
}];

function showStatus(text, type = 'info') {
  statusMessage.textContent = text;
  statusMessage.className = `status-message ${type}`;
}

function hideStatus() {
  statusMessage.classList.add('hidden');
}

function cleanupImageUrls() {
  images.forEach((item) => {
    if (item.url) URL.revokeObjectURL(item.url);
  });
}

function startSession(items, deleteEnabled) {
  cleanupImageUrls();
  images = items;
  keptImages = [];
  rejectedImages = [];
  currentIndex = 0;
  canDeleteFromDisk = deleteEnabled;

  if (images.length === 0) {
    showStatus('No image files were selected.', 'error');
    return;
  }

  hideStatus();
  appSection.classList.remove('hidden');
  actionButtons.classList.add('hidden');
  debugNav.classList.remove('hidden');
  renderView();
}

async function loadFromFileHandles(handles) {
  const items = await Promise.all(
    handles.map(async (handle) => {
      const file = await handle.getFile();
      if (!file.type.startsWith('image/')) return null;
      return {
        file,
        url: URL.createObjectURL(file),
        handle,
      };
    }),
  );
  startSession(items.filter(Boolean), true);
}

function loadFromFiles(files) {
  const items = files
    .filter((f) => f.type.startsWith('image/'))
    .map((file) => ({ file, url: URL.createObjectURL(file), handle: null }));
  startSession(items, false);
}

btnPickFiles.addEventListener('click', async () => {
  if (!window.showOpenFilePicker) {
    showStatus(
      'Your browser cannot delete files from disk. Use Chrome or Edge, or use the preview-only upload below.',
      'error',
    );
    return;
  }

  try {
    const handles = await window.showOpenFilePicker({
      multiple: true,
      mode: 'readwrite',
      types: imagePickerTypes,
    });
    await loadFromFileHandles(handles);
  } catch (err) {
    if (err.name !== 'AbortError') {
      showStatus(`Could not open files: ${err.message}`, 'error');
    }
  }
});

fileInput.addEventListener('change', (e) => {
  const files = Array.from(e.target.files || []);
  if (files.length === 0) return;

  loadFromFiles(files);
  if (!canDeleteFromDisk) {
    showStatus(
      'Preview mode: rejected images stay on your computer. Use the main button to enable deletion.',
      'info',
    );
  }
});

function canAct() {
  return currentIndex < images.length && !isTransitioning && !isDragging;
}

async function removeRejectedFromDisk(item) {
  if (!item.handle || typeof item.handle.remove !== 'function') {
    return { deleted: false, skipped: true };
  }

  try {
    await item.handle.remove();
    if (item.url) URL.revokeObjectURL(item.url);
    item.url = '';
    item.deletedFromDisk = true;
    return { deleted: true };
  } catch (err) {
    return { deleted: false, error: err.message };
  }
}

function renderView() {
  updateSummary();

  if (currentIndex >= images.length) {
    showDone();
    return;
  }

  cardStack.style.display = 'flex';
  hintsEl.style.display = 'block';
  resetCardTransform();
  card.classList.add('entering');

  const item = images[currentIndex];
  if (!item.url && item.deletedFromDisk) {
    cardImage.removeAttribute('src');
    cardImage.alt = 'Deleted';
  } else {
    cardImage.src = item.url;
    cardImage.alt = item.file.name || 'Image';
  }

  progressEl.textContent = `Image ${currentIndex + 1} of ${images.length}`;

  requestAnimationFrame(() => {
    requestAnimationFrame(() => card.classList.remove('entering'));
  });
}

function showDone() {
  cardStack.style.display = 'none';
  hintsEl.style.display = 'none';
  debugNav.classList.add('hidden');
  actionButtons.classList.add('hidden');
  progressEl.textContent = 'No more images';

  const deletedCount = rejectedImages.filter((item) => item.deletedFromDisk).length;
  if (canDeleteFromDisk && deletedCount > 0) {
    showStatus(
      `Done. ${deletedCount} rejected image${deletedCount === 1 ? '' : 's'} deleted from your computer.`,
      'success',
    );
  }
}

function updateSummary() {
  const deletedCount = rejectedImages.filter((item) => item.deletedFromDisk).length;
  let text = `Kept: ${keptImages.length} · Rejected: ${rejectedImages.length}`;
  if (canDeleteFromDisk) {
    text += ` · Deleted from disk: ${deletedCount}`;
  }
  summaryEl.textContent = text;
}

function resetCardTransform() {
  offsetX = 0;
  card.style.transform = '';
  card.style.opacity = '1';
  stampKeep.style.opacity = '0';
  stampReject.style.opacity = '0';
}

function applyDragVisual(x) {
  const rotate = x * 0.08;
  card.style.transform = `translateX(${x}px) rotate(${rotate}deg)`;
  const intensity = Math.min(Math.abs(x) / SWIPE_THRESHOLD, 1);
  if (x > 0) {
    stampKeep.style.opacity = intensity;
    stampReject.style.opacity = '0';
  } else if (x < 0) {
    stampReject.style.opacity = intensity;
    stampKeep.style.opacity = '0';
  } else {
    stampKeep.style.opacity = '0';
    stampReject.style.opacity = '0';
  }
}

function runExitAnimation(direction) {
  const exitX = direction === 'right' ? window.innerWidth : -window.innerWidth;

  card.classList.remove('dragging');
  card.style.transform = `translateX(${exitX}px) rotate(${direction === 'right' ? 20 : -20}deg)`;
  card.style.opacity = '0';

  currentIndex++;

  setTimeout(() => {
    isTransitioning = false;
    renderView();
  }, 350);
}

function keepImage() {
  if (!canAct()) return;
  isTransitioning = true;
  keptImages.push(images[currentIndex]);
  runExitAnimation('right');
}

async function rejectImage() {
  if (!canAct()) return;
  isTransitioning = true;

  const item = images[currentIndex];
  rejectedImages.push(item);

  const result = await removeRejectedFromDisk(item);

  if (result.deleted) {
    updateSummary();
  } else if (result.error) {
    showStatus(`Could not delete ${item.file.name}: ${result.error}`, 'error');
  } else if (result.skipped && !canDeleteFromDisk) {
    // Preview-only upload; file remains on disk (status shown at upload time).
  } else if (result.skipped) {
    showStatus(`Could not delete ${item.file.name} (no file access).`, 'error');
  }

  runExitAnimation('left');
}

function snapBack() {
  card.classList.remove('dragging');
  offsetX = 0;
  card.style.transform = 'translateX(0) rotate(0deg)';
  stampKeep.style.opacity = '0';
  stampReject.style.opacity = '0';
}

function finishDrag() {
  if (!isDragging) return;
  isDragging = false;
  card.classList.remove('dragging');

  if (offsetX >= SWIPE_THRESHOLD) {
    keepImage();
  } else if (offsetX <= -SWIPE_THRESHOLD) {
    void rejectImage();
  } else {
    snapBack();
  }
}

function onDragStart(clientX) {
  if (!canAct()) return;
  isDragging = true;
  startX = clientX;
  card.classList.add('dragging');
  card.classList.remove('entering');
}

function onDragMove(clientX) {
  if (!isDragging) return;
  offsetX = clientX - startX;
  applyDragVisual(offsetX);
}

document.addEventListener('keydown', (e) => {
  if (appSection.classList.contains('hidden')) return;
  if (!canAct()) return;
  if (e.key !== 'ArrowLeft' && e.key !== 'ArrowRight') return;

  e.preventDefault();

  if (e.key === 'ArrowRight') {
    keepImage();
  } else {
    void rejectImage();
  }
});

card.addEventListener('mousedown', (e) => {
  e.preventDefault();
  onDragStart(e.clientX);
});

document.addEventListener('mousemove', (e) => {
  onDragMove(e.clientX);
});

document.addEventListener('mouseup', () => {
  finishDrag();
});

card.addEventListener('touchstart', (e) => {
  if (e.touches.length !== 1) return;
  onDragStart(e.touches[0].clientX);
}, { passive: true });

document.addEventListener('touchmove', (e) => {
  if (!isDragging) return;
  onDragMove(e.touches[0].clientX);
}, { passive: true });

document.addEventListener('touchend', () => {
  finishDrag();
});

btnKeep.addEventListener('click', keepImage);
btnReject.addEventListener('click', () => {
  void rejectImage();
});

btnPrev.addEventListener('click', () => {
  if (currentIndex > 0 && !isTransitioning) {
    currentIndex--;
    renderView();
  }
});

btnNext.addEventListener('click', () => {
  if (currentIndex < images.length - 1 && !isTransitioning) {
    currentIndex++;
    renderView();
  }
});
