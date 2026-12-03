-- Viewport: shows a 3D model inside a UI ViewportFrame, framed from the front.
local Viewport = {}

function Viewport.new(props): ViewportFrame
	local frame = Instance.new("ViewportFrame")
	frame.BackgroundTransparency = 1
	frame.Ambient = Color3.fromRGB(200, 200, 210)
	frame.LightColor = Color3.fromRGB(255, 250, 240)
	frame.LightDirection = Vector3.new(-1, -2, 1)
	for key, value in props do
		frame[key] = value
	end
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.Parent = frame
	frame.CurrentCamera = camera
	return frame
end

-- Put model in the viewport and aim the camera at its front (-Z side).
function Viewport.show(frame: ViewportFrame, model: Model, distanceScale: number?)
	model.Parent = frame
	local cf, size = model:GetBoundingBox()
	local radius = size.Magnitude / 2
	local distance = radius / math.tan(math.rad(frame.CurrentCamera.FieldOfView / 2)) * (distanceScale or 1)
	local target = cf.Position
	frame.CurrentCamera.CFrame = CFrame.lookAt(target + Vector3.new(distance * 0.35, distance * 0.25, -distance), target)
end

return Viewport
