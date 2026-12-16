local M = {}

---Find the Google Test filter pattern (`*Suite.TestName`) for the TEST macro under the cursor.
---@return string?
function M.get_test_under_cursor()
  local node = vim.treesitter.get_node()
  if not node then return nil end

  while node do
    if node:type() == "function_definition" then
      local func_declarator = node:field("declarator")[1]
      if func_declarator then
        local identifier = func_declarator:field("declarator")[1]
        if identifier and identifier:type() == "identifier" then
          local func_name = vim.treesitter.get_node_text(identifier, 0)
          if func_name:match "^[A-Z_]*TEST[A-Z_]*$" then
            local param_list = func_declarator:field("parameters")[1]
            if param_list and param_list:type() == "parameter_list" then
              local params = {}
              for child in param_list:iter_children() do
                if child:type() == "parameter_declaration" then
                  local type_node = child:field("type")[1]
                  if type_node and type_node:type() == "type_identifier" then
                    table.insert(params, vim.treesitter.get_node_text(type_node, 0))
                  end
                end
              end

              if #params >= 2 then
                local test_suite = vim.trim(params[1])
                local test_name = vim.trim(params[2])
                return string.format("*%s.%s", test_suite, test_name)
              end
            end
          end
        end
      end
    end
    node = node:parent()
  end

  return nil
end

return M
