function o.rebind(keys, description, dispatcher, options)
	hl.unbind(keys)
	o.bind(keys, description, dispatcher, options)
end

require("hypr.custom.bindings.personal")
require("hypr.custom.bindings.applications")
require("hypr.custom.bindings.workspaces")
require("hypr.custom.bindings.omacale")
require("hypr.custom.bindings.kotodama")
