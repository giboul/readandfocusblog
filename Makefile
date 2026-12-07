# Builds the blog with pandoc (and LaTeX for the PDFs).
#
#   make           build the site into public/
#   make html      only the web pages (no LaTeX needed)
#   make pdf       only the PDFs that are out of date
#   make -B pdf    recompile all the PDFs
#   make serve     build, serve on http://localhost:8080 and rebuild when a file changes
#   make clean     delete public/
#
# Foo.md becomes Foo.html and Foo.pdf, README.md is the home page,
# and files starting with "_" are not published.

OUT = public

articles := $(filter-out articles/_%,$(wildcard articles/*.md))
sessions := $(filter-out sessions/_%,$(wildcard sessions/*.md))
html := $(OUT)/index.html $(patsubst %.md,$(OUT)/%.html,$(articles) $(sessions))
pdf := $(patsubst %.md,$(OUT)/%.pdf,$(articles))
static := $(addprefix $(OUT)/,style.css $(wildcard fonts/*) favicon.png)

all: html pdf
html: $(html) $(static)
pdf: $(pdf)

PANDOC = @mkdir -p $(@D); pandoc $< --output=$@
HTML = $(PANDOC) --from=markdown-implicit_figures-smart --lua-filter=pandoc/site.lua

# Web pages. Each kind has its template, and pandoc/site.lua writes the lists of sessions and articles.
$(OUT)/index.html: README.md
	$(HTML) --template=pandoc/home.html
$(OUT)/sessions/%.html: sessions/%.md
	$(HTML) --template=pandoc/session.html
$(OUT)/articles/%.html: articles/%.md
	$(HTML) --template=pandoc/article.html
# Pages list each other, so a change to any of them rebuilds them all.
$(html): $(articles) $(sessions) $(wildcard pandoc/*.html) pandoc/site.lua

$(OUT)/%.pdf: %.md pandoc/article.tex pandoc/lettrine.lua
	$(PANDOC) --pdf-engine=xelatex --template=pandoc/article.tex --lua-filter=pandoc/lettrine.lua --shift-heading-level-by=-1

$(OUT)/%: %
	@mkdir -p $(@D); cp $< $@

serve: all
	@python3 -m http.server 8080 --directory $(OUT) & trap "kill $$!" EXIT INT TERM; \
	while sleep 1; do $(MAKE) --silent; done

clean:
	rm -rf $(OUT)

.PHONY: all html pdf serve clean
