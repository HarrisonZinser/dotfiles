-- C++ filetype plugin
-- Disable cindent when TreeSitter indentexpr is active to avoid conflicts
--
-- Background: Both cindent and TreeSitter indent can be active simultaneously,
-- which can cause incorrect indentation behavior. When TreeSitter sets an
-- indentexpr, we should disable cindent to let TreeSitter handle indentation.
--
-- We use vim.schedule to ensure this runs after all indent plugins have loaded.

vim.schedule(function()
    if vim.bo.indentexpr ~= '' and vim.bo.indentexpr:match('treesitter') then
        vim.bo.cindent = false
    end
end)
