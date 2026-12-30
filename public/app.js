'use strict';
(() => {
  const $ = id => document.getElementById(id);
  const menu = document.querySelector('.nav-toggle');
  const navigation = $('navigation');
  const dialog = $('preview-dialog');
  document.documentElement.classList.add('js');

  // Navigation works on every page.
  function closeMenu(restoreFocus = false) {
    if (!menu) return;
    menu.setAttribute('aria-expanded', 'false');
    navigation.classList.remove('open');
    if (restoreFocus) menu.focus();
  }
  menu?.addEventListener('click', () => {
    const open = menu.getAttribute('aria-expanded') !== 'true';
    menu.setAttribute('aria-expanded', String(open));
    navigation.classList.toggle('open', open);
  });
  navigation?.querySelectorAll('a').forEach(link => link.addEventListener('click', () => closeMenu()));
  document.addEventListener('keydown', event => {
    document.documentElement.classList.add('keyboard-input');
    if (event.key === 'Escape' && !dialog?.open && menu?.getAttribute('aria-expanded') === 'true') closeMenu(true);
  });
  document.addEventListener('pointerdown', () => document.documentElement.classList.remove('keyboard-input'), {passive:true});
  matchMedia('(min-width: 761px)').addEventListener('change', event => {
    if (event.matches) closeMenu();
  });

  const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
  const feedback = new Map();
  function settle(element, event) {
    if (!event || event.detail === 0 || reducedMotion.matches) return;
    const existing = feedback.get(element);
    const opacity = existing ? getComputedStyle(element).opacity : .86;
    existing?.cancel();
    const animation = element.animate([{opacity}, {opacity:1}], {duration:180,easing:'cubic-bezier(.23,1,.32,1)'});
    feedback.set(element, animation);
    animation.onfinish = () => feedback.delete(element);
  }
  const historyStage = $('habit-history');
  if (historyStage && window.KeptGlass && location.protocol !== 'file:') {
    try {
      window.KeptGlass.create(historyStage, {
        background: 'history.svg',
        rimWidth: 23,
        bend: 4,
        dispersion: 0.24,
        zoom: 1
      });
    } catch {
      // The photo uses its CSS background if the optional lens cannot start.
    }
  }
  reducedMotion.addEventListener('change', () => {
    if (reducedMotion.matches) {
      feedback.forEach(animation => animation.cancel());
      feedback.clear();
    }
  });

  // One live studio moves into the native dialog, preserving state and IDs.
  if ($('studio-body') && typeof dialog?.showModal === 'function') {
    const studio = $('studio-body'), slot = $('studio-slot');
    const content = dialog.querySelector('.dialog-scroll');
    const close = $('close-preview');
    let previewTrigger, previousScroll = 0, dialogAnimation;
    document.querySelectorAll('[data-open-preview]').forEach(trigger => {
      trigger.addEventListener('click', event => {
        if (dialog.open || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
        previousScroll = scrollY;
        try { dialog.showModal(); }
        catch { return; }
        // The anchor keeps its inline fallback until the modal actually opens.
        event.preventDefault();
        previewTrigger = trigger;
        slot.style.minHeight = slot.offsetHeight + 'px';
        document.body.classList.add('preview-open');
        $('dialog-body').append(studio);
        content.scrollTop = 0;
        close.focus({preventScroll:true});
        if (!reducedMotion.matches && event.detail !== 0) {
          dialogAnimation = dialog.animate([{opacity:.92},{opacity:1}], {duration:140,easing:'ease-out'});
        }
      });
      trigger.setAttribute('aria-haspopup', 'dialog');
      trigger.hidden = false;
    });
    close.addEventListener('click', () => dialog.close());
    document.querySelector('.dialog-close-bottom').addEventListener('click', () => dialog.close());
    dialog.addEventListener('click', event => {
      if (event.target !== dialog) return;
      const r = dialog.getBoundingClientRect();
      if (event.clientX < r.left || event.clientX > r.right || event.clientY < r.top || event.clientY > r.bottom) dialog.close();
    });
    dialog.addEventListener('close', () => {
      dialogAnimation?.cancel(); slot.append(studio); slot.style.minHeight = '';
      document.body.classList.remove('preview-open');
      scrollTo({top:previousScroll,behavior:'instant'});
      (previewTrigger?.getClientRects().length ? previewTrigger : menu)?.focus({preventScroll:true});
    });
    reducedMotion.addEventListener('change', () => { if (reducedMotion.matches) dialogAnimation?.cancel(); });
  }

  const viewer = $('photos');
  if (!viewer) return;
  const slides = [...document.querySelectorAll('[data-slide]')].map(a => ({
    image:a.querySelector('img'), title:a.closest('figure').querySelector('h3').textContent
  }));
  const photo = $('large-photo'), scroll = viewer.querySelector('.photo-scroll');
  const zoom = $('zoom'), dismiss = viewer.querySelector('.photo-close');
  let current = 0, focusReturn, touchStart;
  let collection = slides;
  const themes = [];
  const french = document.documentElement.lang.startsWith('fr');
  for (const mode of ['dark','light']) {
    for (const button of document.querySelectorAll('[data-choice="palette"] button')) {
      const title = button.textContent + ' · ' + (mode==='dark' ? (french?'Sombre':'Dark') : (french?'Clair':'Light'));
      const image = new Image(804,1748);
      image.loading = 'lazy';
      image.alt = (french?'Vue d’ensemble · ':'Overview · ')+title;
      image.dataset.source = 'screenshots/themes/'+mode+'-'+button.dataset.value+'.webp';
      themes.push({image,title});
    }
  }

  function magnify(on) {
    scroll.classList.toggle('zoomed',on);
    zoom.setAttribute('aria-pressed',String(on));
    zoom.textContent = on ? zoom.dataset.fit : zoom.dataset.zoom;
    scroll.scrollTop = 0;
    scroll.scrollLeft = Math.max(0, (scroll.scrollWidth - scroll.clientWidth) / 2);
  }
  function showSlide(n) {
    current = (n + collection.length) % collection.length;
    const {image,title} = collection[current];
    photo.src = image.dataset.source || image.src;
    photo.alt = image.alt;
    photo.style.setProperty('--natural',image.getAttribute('width')+'px');
    $('photo-title').textContent = title+' · '+(current+1)+' / '+collection.length;
    magnify(false);
  }
  if (typeof viewer.showModal === 'function') {
    document.querySelectorAll('[data-shot]').forEach(link => {
      link.setAttribute('aria-haspopup','dialog');
      link.addEventListener('click',event => {
        if (event.metaKey || event.ctrlKey || event.shiftKey || event.altKey || viewer.open) return;
        try { viewer.showModal(); } catch { return; }
        event.preventDefault();
        focusReturn = link;
        document.body.classList.add('preview-open');
        collection = link.closest('#studio-body') ? themes : slides;
        showSlide(Number(link.dataset.shot));
        dismiss.focus({preventScroll:true});
      });
    });
  }
  viewer.addEventListener('close',() => {
    if (!dialog.open) document.body.classList.remove('preview-open');
    focusReturn?.focus({preventScroll:true});
  });
  dismiss.addEventListener('click', () => viewer.close());
  viewer.addEventListener('click', event => {
    if (event.target !== viewer) return;
    const r = viewer.getBoundingClientRect();
    if (event.clientX < r.left || event.clientX > r.right || event.clientY < r.top || event.clientY > r.bottom) viewer.close();
  });
  $('prev').addEventListener('click', () => showSlide(current-1));
  $('next').addEventListener('click', () => showSlide(current+1));
  zoom.addEventListener('click', () => magnify(!scroll.classList.contains('zoomed')));
  photo.addEventListener('click',() => zoom.click());
  viewer.addEventListener('keydown',event => {
    if (event.altKey || event.metaKey || event.ctrlKey) return;
    if (event.key==='ArrowLeft' || event.key==='ArrowRight') {
      if (scroll.classList.contains('zoomed') && event.target === scroll) return;
      event.preventDefault();
      showSlide(current+(event.key==='ArrowLeft' ? -1 : 1));
    }
  });
  scroll.addEventListener('touchstart',event => {
    touchStart = event.touches.length===1 && !scroll.classList.contains('zoomed') ? event.touches[0] : null;
  },{passive:true});
  scroll.addEventListener('touchcancel',() => {touchStart=null;},{passive:true});
  scroll.addEventListener('touchend',event => {
    if (!touchStart) return;
    const dx = event.changedTouches[0].clientX - touchStart.clientX;
    const dy = event.changedTouches[0].clientY - touchStart.clientY;
    touchStart = null;
    if (Math.abs(dx)>48 && Math.abs(dx)>1.4*Math.abs(dy)) showSlide(current+(dx<0 ? 1 : -1));
  },{passive:true});

  // Pair each display mode with the corresponding simulator capture.
  const deviceDark = matchMedia('(prefers-color-scheme: dark)');
  const defaults = {display:'dark', palette:'kept', art:''};
  const state = {...defaults};
  const controls = document.querySelector('.studio-controls');
  const groups = [...controls.querySelectorAll('[data-choice]')];
  const sample = $('preview-stage'), phone = $('phone');
  function paint(event) {
    const mode = state.display === 'system' ? (deviceDark.matches?'dark':'light') : state.display;
    const index = themes.findIndex(t => t.image.dataset.source.endsWith('/'+mode+'-'+state.palette+'.webp'));
    const {image,title} = themes[index];
    for (const group of groups) {
      const key = group.dataset.choice;
      group.querySelectorAll('button').forEach(button => {
        const chosen = button.dataset.value === state[key];
        button.setAttribute('aria-pressed',String(chosen));
        if (button.dataset.palette) button.dataset.mode = mode;
        if (chosen) $('value-'+key).textContent = button.querySelector('img')?.alt || button.textContent;
      });
    }
    sample.dataset.palette = state.palette;
    sample.dataset.mode = mode;
    sample.style.setProperty('--theme-glow','var(--kept-accent)');
    $('studio-icon').src = 'assets/kept'+state.art+'.png';
    $('icon-name').textContent = title;
    if (phone.getAttribute("src") !== image.dataset.source) {
      phone.src = image.dataset.source;
      phone.alt = image.alt;
      phone.width = Number(image.getAttribute('width'));
      phone.height = Number(image.getAttribute('height'));
      settle(phone,event);
    } else settle(sample,event);
    for (const a of [$('studio-photo'),$('expand-studio')]) {
      a.dataset.shot = String(index);
      a.href = image.dataset.source;
    }
  }
  groups.forEach(group => group.addEventListener('click',event => {
    const button = event.target.closest('button');
    if (!button) return;
    state[group.dataset.choice] = button.dataset.value;
    paint(event);
  }));
  deviceDark.addEventListener('change', () => paint());
  $('restore').addEventListener('click', event => {
    Object.assign(state,defaults);
    controls.querySelector('[data-choice=palette]').scrollLeft = 0;
    paint(event);
  });
  controls.hidden = false;
  paint();
})();
