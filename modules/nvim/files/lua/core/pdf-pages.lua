-- snacks.image shows a single page of a PDF, so these mappings swap which
-- page the buffer's placement renders.
local M = {}

local function page_count(buf, file)
  if not vim.b[buf].pdf_page_count then
    -- Ask Ghostscript directly: `magick identify` would rasterise every page.
    local program = ("(%s) (r) file runpdfbegin pdfpagecount = quit"):format(file:gsub("[\\()]", "\\%0"))
    local result = vim.system({ "gs", "-q", "-dNODISPLAY", "-dNOSAFER", "-c", program }, { text = true }):wait()
    vim.b[buf].pdf_page_count = tonumber(vim.trim(result.stdout or "")) or 1
  end
  return vim.b[buf].pdf_page_count
end

local function show(buf, page)
  local file = vim.api.nvim_buf_get_name(buf)
  local count = page_count(buf, file)
  page = math.max(1, math.min(page, count))
  if page ~= (vim.b[buf].pdf_page or 1) then
    vim.b[buf].pdf_page = page
    local placement = require("snacks").image.placement
    placement.clean(buf)
    placement.new(buf, file .. "#page=" .. page, { conceal = true, auto_resize = true })
  end
  vim.api.nvim_echo({ { ("page %d/%d"):format(page, count) } }, false, {})
end

function M.setup()
  vim.api.nvim_create_autocmd("FileType", {
    group = vim.api.nvim_create_augroup("PdfPages", { clear = true }),
    pattern = "image",
    callback = function(event)
      local buf = event.buf
      if not vim.api.nvim_buf_get_name(buf):lower():match("%.pdf$") then
        return
      end
      local function map(lhs, target, desc)
        vim.keymap.set("n", lhs, function()
          show(buf, target())
        end, { buffer = buf, nowait = true, desc = desc })
      end
      local function current()
        return vim.b[buf].pdf_page or 1
      end
      map("J", function()
        return current() + vim.v.count1
      end, "Next PDF page")
      map("K", function()
        return current() - vim.v.count1
      end, "Previous PDF page")
      map("gg", function()
        return 1
      end, "First PDF page")
      map("G", function()
        return vim.v.count > 0 and vim.v.count or math.huge
      end, "Last PDF page, or page {count}")
    end,
  })
end

return M
