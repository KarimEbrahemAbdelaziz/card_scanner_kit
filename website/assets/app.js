// Card Scanner Kit documentation site: theme toggle, code highlighting and
// copy buttons, tabs, and the docs sidebar. No dependencies.
(function () {
  'use strict';

  // Theme ------------------------------------------------------------------
  var root = document.documentElement;
  function storedTheme() {
    try { return localStorage.getItem('theme'); } catch (e) { return null; }
  }
  function applyTheme(theme) {
    if (theme === 'light' || theme === 'dark') root.setAttribute('data-theme', theme);
    else root.removeAttribute('data-theme');
  }
  applyTheme(storedTheme());

  function currentTheme() {
    var set = root.getAttribute('data-theme');
    if (set) return set;
    return window.matchMedia('(prefers-color-scheme: dark)').matches ? 'dark' : 'light';
  }

  document.addEventListener('DOMContentLoaded', function () {
    var toggle = document.querySelector('[data-theme-toggle]');
    if (toggle) {
      toggle.addEventListener('click', function () {
        var next = currentTheme() === 'dark' ? 'light' : 'dark';
        applyTheme(next);
        try { localStorage.setItem('theme', next); } catch (e) { /* private mode */ }
      });
    }

    highlightAll();
    addCopyButtons();
    setUpTabs();
    setUpSidebar();
    setUpShowcase();
  });

  // Syntax highlighting for Dart, YAML, XML, Ruby and shell snippets --------
  var DART_KEYWORDS = /^(abstract|as|async|await|break|case|catch|class|const|continue|default|else|enum|extends|extension|final|for|if|implements|import|in|is|late|library|mixin|new|null|on|override|part|required|return|sealed|static|super|switch|this|throw|true|false|try|var|void|when|while|with|yield)$/;

  function escapeHtml(text) {
    return text.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
  }

  function highlight(code, language) {
    var patterns;
    if (language === 'dart' || language === 'kotlin' || language === 'swift') {
      patterns = [
        ['c', /\/\/[^\n]*|\/\*[\s\S]*?\*\//y],
        ['s', /'(?:\\.|[^'\\\n])*'|"(?:\\.|[^"\\\n])*"/y],
        ['a', /@\w+/y],
        ['n', /\b\d+(?:\.\d+)?\b/y],
        ['w', /[A-Za-z_]\w*/y],
      ];
    } else if (language === 'yaml') {
      patterns = [
        ['c', /#[^\n]*/y],
        ['s', /'[^'\n]*'|"[^"\n]*"/y],
        ['k', /[A-Za-z_][\w-]*(?=:)/y],
        ['n', /\b\d+(?:\.\d+)*\b/y],
      ];
    } else if (language === 'xml') {
      patterns = [
        ['c', /<!--[\s\S]*?-->/y],
        ['k', /<\/?[\w:-]+|\/?>/y],
        ['s', /"[^"]*"/y],
      ];
    } else if (language === 'ruby' || language === 'sh') {
      patterns = [
        ['c', /#[^\n]*/y],
        ['s', /'[^'\n]*'|"[^"\n]*"/y],
        ['k', /\b(do|end|if|next|platform|post_install|unless|flutter|cd|dart|adb)\b/y],
      ];
    } else {
      return escapeHtml(code);
    }

    var out = '';
    var i = 0;
    while (i < code.length) {
      var matched = false;
      for (var p = 0; p < patterns.length; p++) {
        var kind = patterns[p][0];
        var re = patterns[p][1];
        re.lastIndex = i;
        var m = re.exec(code);
        if (m && m.index === i && m[0].length > 0) {
          var text = escapeHtml(m[0]);
          if (kind === 'w') {
            if (DART_KEYWORDS.test(m[0])) out += '<span class="tok-k">' + text + '</span>';
            else if (/^[A-Z]/.test(m[0])) out += '<span class="tok-t">' + text + '</span>';
            else out += text;
          } else {
            out += '<span class="tok-' + kind + '">' + text + '</span>';
          }
          i += m[0].length;
          matched = true;
          break;
        }
      }
      if (!matched) {
        out += escapeHtml(code[i]);
        i++;
      }
    }
    return out;
  }

  function highlightAll() {
    var blocks = document.querySelectorAll('pre code[class*="language-"]');
    for (var b = 0; b < blocks.length; b++) {
      var block = blocks[b];
      var language = (block.className.match(/language-(\w+)/) || [])[1];
      block.innerHTML = highlight(block.textContent, language);
    }
  }

  // Copy buttons -----------------------------------------------------------
  function addCopyButtons() {
    var targets = document.querySelectorAll('pre, .install');
    for (var t = 0; t < targets.length; t++) {
      (function (target) {
        var existing = target.querySelector('.copy');
        var button = existing || document.createElement('button');
        if (!existing) {
          button.className = 'copy';
          button.type = 'button';
          button.textContent = 'Copy';
          target.appendChild(button);
        }
        button.setAttribute('aria-label', 'Copy code');
        button.addEventListener('click', function () {
          var code = target.querySelector('code');
          var text = code ? code.textContent : '';
          if (!navigator.clipboard) return;
          navigator.clipboard.writeText(text).then(function () {
            button.textContent = 'Copied';
            setTimeout(function () { button.textContent = 'Copy'; }, 1500);
          });
        });
      })(targets[t]);
    }
  }

  // Tabs -------------------------------------------------------------------
  function setUpTabs() {
    var groups = document.querySelectorAll('[data-tabs]');
    for (var g = 0; g < groups.length; g++) {
      (function (group) {
        var tabs = group.querySelectorAll('[role="tab"]');
        for (var t = 0; t < tabs.length; t++) {
          tabs[t].addEventListener('click', function (event) {
            for (var u = 0; u < tabs.length; u++) {
              var selected = tabs[u] === event.currentTarget;
              tabs[u].setAttribute('aria-selected', selected ? 'true' : 'false');
              var panel = document.getElementById(tabs[u].getAttribute('aria-controls'));
              if (panel) panel.hidden = !selected;
            }
          });
        }
      })(groups[g]);
    }
  }

  // Docs sidebar: highlight the section in view; mobile toggle -------------
  function setUpSidebar() {
    var sidebar = document.querySelector('.sidebar');
    if (!sidebar) return;
    var menu = document.querySelector('[data-menu-toggle]');
    if (menu) {
      menu.addEventListener('click', function () {
        var open = sidebar.classList.toggle('open');
        menu.setAttribute('aria-expanded', open ? 'true' : 'false');
      });
      sidebar.addEventListener('click', function (event) {
        if (event.target.tagName === 'A') {
          sidebar.classList.remove('open');
          menu.setAttribute('aria-expanded', 'false');
        }
      });
    }

    var links = sidebar.querySelectorAll('a[href^="#"]');
    var byId = {};
    for (var l = 0; l < links.length; l++) byId[links[l].getAttribute('href').slice(1)] = links[l];
    if (!('IntersectionObserver' in window)) return;
    var observer = new IntersectionObserver(function (entries) {
      entries.forEach(function (entry) {
        if (!entry.isIntersecting) return;
        var link = byId[entry.target.id];
        if (!link) return;
        for (var k = 0; k < links.length; k++) links[k].classList.remove('active');
        link.classList.add('active');
      });
    }, { rootMargin: '-80px 0px -70% 0px' });
    Object.keys(byId).forEach(function (id) {
      var section = document.getElementById(id);
      if (section) observer.observe(section);
    });
  }
  // Feature showcase: previous and next buttons for the sideways row ---------
  function setUpShowcase() {
    var row = document.querySelector('.showcase');
    var buttons = document.querySelectorAll('[data-showcase]');
    if (!row || !buttons.length) return;
    var reduceMotion = window.matchMedia &&
      window.matchMedia('(prefers-reduced-motion: reduce)').matches;
    function step() {
      var panel = row.querySelector('figure');
      return panel ? panel.getBoundingClientRect().width + 20 : row.clientWidth;
    }
    function update() {
      var end = row.scrollWidth - row.clientWidth - 2;
      for (var i = 0; i < buttons.length; i++) {
        var forward = buttons[i].getAttribute('data-showcase') === '1';
        buttons[i].disabled = forward ? row.scrollLeft >= end : row.scrollLeft <= 2;
      }
    }
    for (var i = 0; i < buttons.length; i++) {
      buttons[i].addEventListener('click', function () {
        row.scrollBy({
          left: Number(this.getAttribute('data-showcase')) * step(),
          behavior: reduceMotion ? 'auto' : 'smooth',
        });
      });
    }
    row.addEventListener('scroll', update, { passive: true });
    window.addEventListener('resize', update);
    update();
  }
})();
