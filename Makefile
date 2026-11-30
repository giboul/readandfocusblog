# Builds the blog with pandoc (and LaTeX for the PDFs).
#
#   make         build the site into public/
#   make html    the same without the PDFs (no LaTeX needed)
#   make serve   build, serve on http://localhost:8080 and rebuild when a file changes
#   make clean   delete public/
#
# Foo.md becomes Foo.html and Foo.pdf, README.md is the home page,
# and files starting with "_" are not published.

OUT = public

articles := $(filter-out articles/_%,$(wildcard articles/*.md))
sessions := $(filter-out sessions/_%,$(wildcard sessions/*.md))
html := $(OUT)/index.html $(patsubst %.md,$(OUT)/%.html,$(articles) $(sessions))
pdf := $(patsubst %.md,$(OUT)/%.pdf,$(articles))
static := $(addprefix $(OUT)/,style.css $(wildcard fonts/*))

all: html $(pdf)
html: $(html) $(static)

# Each kind of page has its template: pandoc/home.html, session.html and article.html, which include
# the parts they want among head.html, header.html, lists.html and footer.html. pandoc/site.lua writes their lists of sessions and articles.
PAGE = @mkdir -p $(@D); pandoc $< --output=$@ --from=markdown-implicit_figures-smart --lua-filter=pandoc/site.lua --template=pandoc/
$(OUT)/index.html: README.md
	$(PAGE)home.html
$(OUT)/sessions/%.html: sessions/%.md
	$(PAGE)session.html
$(OUT)/articles/%.html: articles/%.md
	$(PAGE)article.html
# Pages list each other, so a change to any of them rebuilds them all.
$(html): $(articles) $(sessions) $(wildcard pandoc/*.html) pandoc/site.lua

# Every article page links to a PDF of itself, written next to it (Foo.html, Foo.pdf).
# pandoc/lettrine.lua decorates the initial of the first paragraph of the article and of each main section;
# the title is the only level 1 heading, as on the web page.
$(OUT)/%.pdf: %.md pandoc/article.tex pandoc/lettrine.lua
	@mkdir -p $(@D); pandoc $< --output=$@ --pdf-engine=xelatex --template=pandoc/article.tex --lua-filter=pandoc/lettrine.lua --shift-heading-level-by=-1

$(OUT)/%: %
	@mkdir -p $(@D); cp $< $@

serve: all
	@python3 -m http.server 8080 --directory $(OUT) & trap "kill $$!" EXIT INT TERM; \
	while sleep 1; do $(MAKE) --silent; done

clean:
	rm -rf $(OUT)

.PHONY: all html serve clean
