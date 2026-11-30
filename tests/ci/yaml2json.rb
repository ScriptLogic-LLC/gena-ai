require "yaml"
require "json"

wf = YAML.load_file(ARGV[0])
# Ruby's Psych maps the bare key `on` to true, like PyYAML; normalise to the string "on".
wf["on"] = wf.delete(true) if wf.key?(true)
puts JSON.generate(wf)
