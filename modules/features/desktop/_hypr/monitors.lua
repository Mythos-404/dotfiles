hl.monitor({
  output = "DP-5",
  mode = "3840x2160@150.0",
  position = "0x0",
  scale = 1.25,
  bitdepth = 10,
})

for ws = 1, 10 do
  hl.workspace_rule({
    workspace = tostring(ws),
    monitor = "DP-5",
    default = ws == 1 or nil,
  })
end
