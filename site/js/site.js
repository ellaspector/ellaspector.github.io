(function () {
  // Scale the 980px desktop canvas down on mid-size screens (tablets, small laptops).
  function fit() {
    var w = document.documentElement.clientWidth;
    var f = w < 1020 && w >= 760 ? (w - 40) / 980 : 1;
    document.documentElement.style.setProperty('--fit', f);
  }
  fit();
  window.addEventListener('resize', fit);

  // Projects / Installations dropdown (click / keyboard; hover handled in CSS).
  document.querySelectorAll('.nav .has-sub > button').forEach(function (btn) {
    btn.addEventListener('click', function () {
      var li = btn.parentElement;
      var open = li.classList.toggle('open');
      btn.setAttribute('aria-expanded', open);
    });
  });
  document.addEventListener('click', function (e) {
    document.querySelectorAll('.nav li.open').forEach(function (li) {
      if (!li.contains(e.target)) { li.classList.remove('open'); li.querySelector('button').setAttribute('aria-expanded', 'false'); }
    });
  });

  // Phone menu.
  var nav = document.querySelector('.nav');
  var toggle = document.querySelector('.menu-toggle');
  var close = document.querySelector('.nav-close');
  function setMenu(open) {
    nav.classList.toggle('open', open);
    toggle.setAttribute('aria-expanded', open);
    document.body.style.overflow = open ? 'hidden' : '';
  }
  if (toggle) toggle.addEventListener('click', function () { setMenu(true); });
  if (close) close.addEventListener('click', function () { setMenu(false); });
  document.addEventListener('keydown', function (e) { if (e.key === 'Escape') setMenu(false); });

  // Back to top.
  var top = document.querySelector('.to-top');
  if (top) top.addEventListener('click', function (e) { e.preventDefault(); window.scrollTo({ top: 0, behavior: 'smooth' }); });

})();
