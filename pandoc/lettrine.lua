-- Pandoc filter for the PDFs: the first paragraph of an article, and of each of
-- its main sections, opens with a large initial, \lettrine{R}{egarding},
-- and is followed by \lettrinepad (see pandoc/article.tex).

-- The web pages mark their initials with <lettrine>Word</lettrine> (see style.css);
-- here the tags are dropped and the rule above decides.
function RawInline(raw)
  if raw.format == "html" and raw.text:match("^</?lettrine>$") then return {} end
end

-- The fenced divs of the web pages (see style.css), as environments of pandoc/article.tex:
-- ::: quote is lifted out of its div, so that the rule of the initials below
-- still sees its headings and paragraphs; ::: answer stays one block, which
-- keeps an initial out of it.
function Div(div)
  if div.classes:includes("quote") then
    local blocks = pandoc.List({ pandoc.RawBlock("latex", "\\begin{quotemarks}") })
    blocks:extend(div.content)
    blocks:insert(pandoc.RawBlock("latex", "\\end{quotemarks}"))
    return blocks
  elseif div.classes:includes("answer") then
    div.content:insert(1, pandoc.RawBlock("latex", "\\begin{answer}"))
    div.content:insert(pandoc.RawBlock("latex", "\\end{answer}"))
    div.classes = {}
    return div
  end
end

-- Quotation marks that may come before the initial: \lettrine[ante=“]{T}{he}.
-- (pandoc reads a paragraph starting with ‘ as starting with ’, hence the last one)
local quotes = { ["\""] = "“", ["'"] = "‘", ["“"] = "“", ["‘"] = "‘", ["«"] = "«", ["’"] = "‘" }

-- Decorates the initial of a paragraph; false when it does not start with a letter.
local function decorate(para)
  local first = para.content[1]
  local word, options = first.text, ""
  for quote, opening in pairs(quotes) do
    if word:sub(1, #quote) == quote then
      word, options = word:sub(#quote + 1), "[ante={" .. opening .. "}]"
      break
    end
  end
  local initial, rest = word:match("^(%a)(.*)$") -- unaccented letters only: Libertine Initials has hardly any others
  if not initial then return false end
  para.content[1] = pandoc.RawInline("latex", "\\lettrine" .. options .. "{" .. initial:upper() .. "}{")
  para.content:insert(2, pandoc.Str(rest))
  para.content:insert(3, pandoc.RawInline("latex", "}"))
  return true
end

function Pandoc(doc)
  -- the sections that open with an initial are those of the highest heading level in use
  local top
  for _, block in ipairs(doc.blocks) do
    if block.t == "Header" and (not top or block.level < top) then top = block.level end
  end

  local blocks, pending = pandoc.List(), true -- pending: the article itself opens with one
  for _, block in ipairs(doc.blocks) do
    blocks:insert(block)
    if block.t == "Header" and block.level == top then
      pending = true
    elseif pending and block.t == "Para" and block.content[1] and block.content[1].t == "Str" then
      -- the first paragraph of text, or none: one opening with "(…)" gets no initial, nor do the next
      pending = false
      if decorate(block) then
        -- keeps what follows clear of the initial when the paragraph is shorter than it
        blocks:insert(pandoc.RawBlock("latex", "\\lettrinepad"))
      end
    end
  end
  doc.blocks = blocks
  return doc
end

-- The link to the source is printed under the date. Pandoc would escape the
-- address as if it were text; \url only needs its % and # escaped.
function Meta(meta)
  if meta.source then
    local address = pandoc.utils.stringify(meta.source):gsub("[%%#]", "\\%0")
    meta.source = pandoc.MetaInlines({ pandoc.RawInline("latex", "\\url{" .. address .. "}") })
    return meta
  end
end
