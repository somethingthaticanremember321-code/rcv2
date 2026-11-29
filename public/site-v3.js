(() => {
  const samples = {
    cereal: {
      name: 'Crunchy Honey Flakes',
      brand: 'Breakfast Cereal · 100g',
      score: 24,
      word: 'Poor',
      tone: 'tone-bad',
      rows: [
        ['red', 'Added Sugar', '34g (Very High)'],
        ['red', 'Seed Oils', 'Canola & Sunflower Oil'],
        ['amber', 'Additives', 'BHT (E321), Yellow 6'],
        ['red', 'Processing', 'NOVA 4 · Ultra-processed'],
      ],
      swap: 'Cleaner swap: Rolled Oats & Raw Honey Granola (88/100) — zero artificial dyes, zero BHT.',
    },
    lotion: {
      name: 'Daily Glow Cream',
      brand: 'Facial Moisturizer · 50ml',
      score: 41,
      word: 'Mediocre',
      tone: 'tone-mid',
      rows: [
        ['red', 'Fragrance', 'Synthetic Parfum'],
        ['amber', 'Preservatives', 'Phenoxyethanol, BHT'],
        ['amber', 'Pore Risk', 'Moderate comedogenic'],
        ['green', 'Skin Helpers', 'Glycerin, Niacinamide'],
      ],
      swap: 'Cleaner swap: Fragrance-Free Ceramide Barrier Cream (91/100) — sensitive-skin safe.',
    },
    yogurt: {
      name: 'Plain Greek Yogurt',
      brand: 'Dairy · 100g',
      score: 94,
      word: 'Excellent',
      tone: 'tone-good',
      rows: [
        ['green', 'Protein', '10.2g (High)'],
        ['green', 'Added Sugar', '0g added sugar'],
        ['green', 'Additives', 'None detected'],
        ['green', 'Processing', 'NOVA 1 · Whole food'],
      ],
      swap: 'Top tier pick: Clean 2-ingredient formula (cultured milk & live active cultures).',
    },
  };

  const card = document.querySelector('[data-scanner-preview]');
  if (card) {
    const titleEl = card.querySelector('[data-p-title]');
    const subEl = card.querySelector('[data-p-sub]');
    const wordEl = card.querySelector('[data-p-word]');
    const scoreEl = card.querySelector('[data-p-score]');
    const ringEl = card.querySelector('[data-p-ring]');
    const rowsEl = card.querySelector('[data-p-rows]');
    const swapEl = card.querySelector('[data-p-swap]');
    const tabs = card.querySelectorAll('[data-sample]');

    const radius = 34;
    const circumference = 2 * Math.PI * radius;
    ringEl.style.strokeDasharray = `${circumference}`;

    const render = (key) => {
      const item = samples[key];
      if (!item) return;

      card.classList.remove('tone-bad', 'tone-mid', 'tone-good');
      card.classList.add(item.tone);

      titleEl.textContent = item.name;
      subEl.textContent = item.brand;
      wordEl.textContent = `${item.word} verdict`;
      scoreEl.textContent = `${item.score}`;

      const offset = circumference * (1 - item.score / 100);
      ringEl.style.strokeDashoffset = `${offset}`;

      rowsEl.innerHTML = item.rows
        .map(
          ([color, label, value]) =>
            `<li><span class="fact-left"><span class="dot dot-${color}"></span>${label}</span><span class="fact-right">${value}</span></li>`
        )
        .join('');

      swapEl.innerHTML = `<strong>Yuck Takeaway:</strong> ${item.swap}`;

      tabs.forEach((btn) => {
        btn.setAttribute('aria-pressed', btn.dataset.sample === key ? 'true' : 'false');
      });
    };

    tabs.forEach((btn) => {
      btn.addEventListener('click', () => render(btn.dataset.sample));
    });

    render('cereal');
  }

  document.querySelectorAll('[data-copy-section]').forEach((btn) => {
    btn.addEventListener('click', async () => {
      const id = btn.dataset.copySection;
      const url = `${window.location.origin}${window.location.pathname}#${id}`;
      try {
        await navigator.clipboard.writeText(url);
        const orig = btn.textContent;
        btn.textContent = 'Copied!';
        setTimeout(() => { btn.textContent = orig; }, 1400);
      } catch (_) {
        window.location.hash = id;
      }
    });
  });

  document.querySelectorAll('[data-print-page]').forEach((btn) => {
    btn.addEventListener('click', () => window.print());
  });

  const links = Array.from(document.querySelectorAll('.toc-list a'));
  if (links.length && 'IntersectionObserver' in window) {
    const map = new Map();
    links.forEach((l) => {
      const id = l.getAttribute('href')?.slice(1);
      const target = id ? document.getElementById(id) : null;
      if (target) map.set(target, l);
    });

    const io = new IntersectionObserver(
      (entries) => {
        entries.forEach((entry) => {
          if (entry.isIntersecting) {
            links.forEach((l) => l.classList.remove('active'));
            const active = map.get(entry.target);
            if (active) active.classList.add('active');
          }
        });
      },
      { rootMargin: '-18% 0px -68% 0px' }
    );

    map.forEach((_, el) => io.observe(el));
  }
})();
