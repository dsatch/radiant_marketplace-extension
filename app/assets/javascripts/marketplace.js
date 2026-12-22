// The marketplace in a page: fills the places its Radius tags leave,
// searches as you type, and asks before extending or deleting an advert.
// Everything works without it, a page at a time.

const get = (url) => fetch(url, { headers: { "X-Requested-With": "XMLHttpRequest" }, credentials: "same-origin" });

// If the page isn't for this visitor, they go to it, to sign in or join.
async function fill(place) {
  const url = place.dataset.marketplacePage;
  delete place.dataset.marketplacePage;
  const response = await get(url).catch(() => null);
  if (!response) return;
  const html = await response.text();
  if (response.redirected || !response.ok || /<html[\s>]/i.test(html)) location.assign(url);
  else place.innerHTML = html;
}

let latest = 0;
async function showTable(form, search) {
  const table = document.getElementById("table");
  if (!table) return;
  const mine = ++latest;
  table.setAttribute("aria-busy", "true");
  const response = await get(`${form.dataset.marketplaceSearch}?${search}`).catch(() => null);
  if (mine !== latest) return; // a later search is on its way
  table.removeAttribute("aria-busy");
  if (response?.ok) table.innerHTML = await response.text();
}

const searchForm = () => document.querySelector("form[data-marketplace-search]");
const search = (form) => showTable(form, new URLSearchParams(new FormData(form)));

let waiting;
document.addEventListener("input", (event) => {
  const form = event.target.closest?.("form[data-marketplace-search]");
  if (!form) return;
  clearTimeout(waiting);
  waiting = setTimeout(() => search(form), 300);
});

document.addEventListener("submit", (event) => {
  const form = event.target;
  if (form.matches("form[data-marketplace-search]")) {
    event.preventDefault();
    clearTimeout(waiting);
    search(form);
  } else if (form.dataset.marketplaceConfirm && !confirm(form.dataset.marketplaceConfirm)) {
    event.preventDefault();
  }
});

document.addEventListener("click", (event) => {
  if (event.defaultPrevented || event.button || event.metaKey || event.ctrlKey || event.shiftKey || event.altKey) return;
  const link = event.target.closest?.("a[href]");
  const form = searchForm();
  if (!link || !form) return;
  const url = new URL(link.href, location.href);
  if (url.origin !== location.origin || url.pathname.replace(/\/$/, "") !== new URL(form.action).pathname) return;

  if (link.closest("#table")) { // another page of the list
    event.preventDefault();
    showTable(form, url.searchParams);
  } else if (url.searchParams.has("query")) { // the browse menu, or a site's own
    event.preventDefault();
    const box = form.elements.query;
    box.value = `${box.value} ${url.searchParams.get("query")}`.trim();
    link.closest("details")?.removeAttribute("open");
    search(form);
  }
});

document.querySelectorAll("[data-marketplace-page]").forEach(fill);
