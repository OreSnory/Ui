local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")

local Gui = gethui and gethui() or game:GetService("CoreGui")

local Theme = {
	Background = Color3.fromRGB(16, 15, 20),
	Panel = Color3.fromRGB(19, 17, 25),
	Stroke = Color3.fromRGB(24, 23, 30),
	Element = Color3.fromRGB(24, 27, 35),
	Row = Color3.fromRGB(27, 26, 36),
	RowHover = Color3.fromRGB(33, 32, 44),
	RowStroke = Color3.fromRGB(42, 41, 56),
	Field = Color3.fromRGB(15, 14, 19),
	Accent = Color3.fromRGB(76, 98, 160),
	AccentHover = Color3.fromRGB(91, 115, 180),
	AccentPress = Color3.fromRGB(62, 80, 135),
	Highlight = Color3.fromRGB(130, 150, 220),
	Text = Color3.fromRGB(233, 233, 233),
	Font = Enum.Font.GothamBold,
	TextSize = 14
}

local Center = UDim2.fromScale(0.5, 0.5)
local Library = {}

local function New(ClassName, Properties, Parent)
	local Object = Instance.new(ClassName)

	if Object:IsA("GuiObject") then
		Object.BorderSizePixel = 0
	end

	if ClassName:find("^Text") then
		Object.BackgroundTransparency = 1
		Object.Font = Theme.Font
		Object.TextColor3 = Theme.Text
		Object.TextSize = Theme.TextSize
		Object.TextXAlignment = Enum.TextXAlignment.Left
	end

	for Property, Value in Properties do
		Object[Property] = Value
	end

	Object.Parent = Parent
	return Object
end

local function Round(Parent, Radius)
	New("UICorner", {
		CornerRadius = UDim.new(0, Radius or 8)
	}, Parent)
end

local function Card(Object, Top, Bottom)
	Object.BackgroundColor3 = Theme.Row
	Object.BackgroundTransparency = 0

	Round(Object, 6)

	New("UIStroke", {
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Color = Theme.RowStroke
	}, Object)

	New("UIPadding", {
		PaddingTop = UDim.new(0, Top or 0),
		PaddingBottom = UDim.new(0, Bottom or 0),
		PaddingLeft = UDim.new(0, 10),
		PaddingRight = UDim.new(0, 8)
	}, Object)
end

local function Tween(Object, Duration, Goal, Style, Direction)
	local Result = TweenService:Create(
		Object,
		TweenInfo.new(Duration, Style or Enum.EasingStyle.Quad, Direction or Enum.EasingDirection.Out),
		Goal
	)

	Result:Play()
	return Result
end

local function IsPress(Input)
	return Input.UserInputType == Enum.UserInputType.MouseButton1
		or Input.UserInputType == Enum.UserInputType.Touch
end

local function NewScroller(Properties, Parent)
	Properties.CanvasSize = UDim2.new()
	Properties.AutomaticCanvasSize = Enum.AutomaticSize.Y
	Properties.ScrollingDirection = Enum.ScrollingDirection.Y
	Properties.ScrollBarImageColor3 = Theme.Accent
	Properties.ScrollBarThickness = 3
	Properties.VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar

	return New("ScrollingFrame", Properties, Parent)
end

local function OnDrag(Handle, Begin, Move)
	local Dragging = false

	Handle.InputBegan:Connect(function(Input)
		if not IsPress(Input) then
			return
		end

		Dragging = true
		Begin(Input)

		Input.Changed:Connect(function()
			if Input.UserInputState == Enum.UserInputState.End then
				Dragging = false
			end
		end)
	end)

	return UserInputService.InputChanged:Connect(function(Input)
		if Dragging and (
			Input.UserInputType == Enum.UserInputType.MouseMovement
			or Input.UserInputType == Enum.UserInputType.Touch
		) then
			Move(Input)
		end
	end)
end

local function MakeDraggable(Handle, Target)
	local DragStart
	local StartPosition

	return OnDrag(Handle, function(Input)
		DragStart = Input.Position
		StartPosition = Target.Position
	end, function(Input)
		local Delta = Input.Position - DragStart

		Tween(Target, 0.12, {
			Position = UDim2.new(
				StartPosition.X.Scale,
				StartPosition.X.Offset + Delta.X,
				StartPosition.Y.Scale,
				StartPosition.Y.Offset + Delta.Y
			)
		})
	end)
end

function Library:CreateWindow(WindowConfig)
	local Environment = getgenv()
	local Previous = Environment.UiLibraryWindow

	if Previous then
		pcall(Previous.Destroy, Previous)
	end

	local Leftover = Gui:FindFirstChild("UiLibrary")

	if Leftover then
		Leftover:Destroy()
	end

	local Window = {}
	local Registry = {}
	local Connections = {}
	local OpenBox
	local OpenOptions
	local OpenElements

	local ConfigFolder = WindowConfig.ConfigFolder or "Mightness"
	local ConfigPath = ConfigFolder .. "/" .. (WindowConfig.ConfigFile or "Config.json")

	local function Register(TabName, Config, Object, Field)
		Registry[Config.Flag or (TabName .. "/" .. Config.Name)] = {
			Object = Object,
			Field = Field,
			Default = Object[Field]
		}
	end

	local Slides = {}

	local function Slide(Options, Height)
		local Running = Slides[Options]

		if Running then
			Running:Cancel()
		end

		Options.ScrollBarImageTransparency = 1

		local Current = Tween(Options, 0.2, {
			Size = UDim2.new(Options.Size.X, UDim.new(0, Height))
		})

		Slides[Options] = Current

		Current.Completed:Connect(function(State)
			if State == Enum.PlaybackState.Completed then
				if Height == 0 then
					Options.Visible = false
				else
					Options.ScrollBarImageTransparency = 0
				end
			end
		end)
	end

	local function CloseDropdown()
		if OpenOptions then
			Slide(OpenOptions, 0)
			OpenElements.ScrollingEnabled = true
			OpenOptions = nil
			OpenBox = nil
			OpenElements = nil
		end
	end

	local ScreenGui = New("ScreenGui", {
		Name = "UiLibrary",
		DisplayOrder = math.huge,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	}, Gui)

	local Main = New("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Theme.Background,
		Position = Center,
		Size = UDim2.fromOffset(650, 400)
	}, ScreenGui)
	Round(Main)

	local Overlay = New("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 100
	}, ScreenGui)

	local NotificationHolder = New("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		BackgroundTransparency = 1,
		Position = UDim2.new(1, -16, 1, -16),
		Size = UDim2.new(0, 320, 1, -32),
		ZIndex = 200
	}, ScreenGui)

	New("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 8)
	}, NotificationHolder)

	local function ToggleUI()
		local Visible = not Main.Visible

		CloseDropdown()

		if Visible then
			Main.Position = Center
		end

		Main.Visible = Visible
		Overlay.Visible = Visible
		NotificationHolder.Visible = Visible
	end

	table.insert(Connections, UserInputService.InputBegan:Connect(function(Input, Processed)
		if not Processed and Input.KeyCode == Enum.KeyCode.RightShift then
			ToggleUI()
		end
	end))

	table.insert(Connections, UserInputService.InputBegan:Connect(function(Input)
		if not OpenOptions or not IsPress(Input) then
			return
		end

		local Pos = Vector2.new(Input.Position.X, Input.Position.Y)

		local function Hits(Object)
			if not Object or not Object.Visible then
				return false
			end

			local Ap = Object.AbsolutePosition
			local As = Object.AbsoluteSize

			return Pos.X >= Ap.X and Pos.X <= Ap.X + As.X
				and Pos.Y >= Ap.Y and Pos.Y <= Ap.Y + As.Y
		end

		if Hits(OpenBox) or Hits(OpenOptions) then
			return
		end

		CloseDropdown()
	end))

	local ResizeHandle = New("Frame", {
		AnchorPoint = Vector2.new(1, 1),
		BackgroundColor3 = Theme.Accent,
		Position = UDim2.fromScale(1, 1),
		Size = UDim2.fromOffset(12, 12),
		Active = true
	}, Main)
	Round(ResizeHandle, 3)

	local ResizeStart
	local StartSize

	table.insert(Connections, OnDrag(ResizeHandle, function(Input)
		ResizeStart = Input.Position
		StartSize = Main.AbsoluteSize
	end, function(Input)
		local Delta = Input.Position - ResizeStart

		Main.Size = UDim2.fromOffset(
			math.clamp(StartSize.X + Delta.X, 500, 800),
			math.clamp(StartSize.Y + Delta.Y, 300, 500)
		)
	end))

	local NotificationCount = 0
	local Offscreen = UDim2.new(1, 40, 0, 0)

	function Window:Notify(NotificationConfig)
		NotificationCount += 1

		local Duration = NotificationConfig.Duration or 5

		local Wrapper = New("Frame", {
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundTransparency = 1,
			LayoutOrder = NotificationCount,
			Size = UDim2.fromScale(1, 0)
		}, NotificationHolder)

		local Card = New("CanvasGroup", {
			AutomaticSize = Enum.AutomaticSize.Y,
			BackgroundColor3 = Theme.Panel,
			GroupTransparency = 1,
			Position = Offscreen,
			Size = UDim2.fromScale(1, 0)
		}, Wrapper)
		Round(Card, 5)

		New("UIStroke", {
			Color = Theme.Accent
		}, Card)

		New("UIPadding", {
			PaddingTop = UDim.new(0, 14),
			PaddingBottom = UDim.new(0, 14),
			PaddingLeft = UDim.new(0, 16),
			PaddingRight = UDim.new(0, 16)
		}, Card)

		New("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 12)
		}, Card)

		New("TextLabel", {
			AutomaticSize = Enum.AutomaticSize.Y,
			LayoutOrder = 1,
			Size = UDim2.fromScale(1, 0),
			Text = NotificationConfig.Text,
			TextSize = 16,
			TextWrapped = true
		}, Card)

		local Track = New("Frame", {
			BackgroundColor3 = Theme.Element,
			LayoutOrder = 2,
			Size = UDim2.new(1, 0, 0, 5)
		}, Card)
		Round(Track, 2)

		local Fill = New("Frame", {
			BackgroundColor3 = Theme.Highlight,
			Size = UDim2.fromScale(1, 1)
		}, Track)
		Round(Fill, 2)

		New("ImageLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = "rbxassetid://5538771868",
			ImageColor3 = Theme.Highlight,
			ImageTransparency = 0.5,
			Position = Center,
			Rotation = 180,
			Size = UDim2.new(1, 13, 1, 10)
		}, Fill)

		Tween(Card, 0.3, {
			Position = UDim2.new(),
			GroupTransparency = 0
		})

		Tween(Fill, Duration, {
			Size = UDim2.fromScale(0, 1)
		}, Enum.EasingStyle.Linear)

		task.delay(Duration, function()
			Tween(Card, 0.25, {
				Position = Offscreen,
				GroupTransparency = 1
			}, nil, Enum.EasingDirection.In).Completed:Wait()

			Wrapper.Size = UDim2.new(1, 0, 0, Wrapper.AbsoluteSize.Y)
			Wrapper.AutomaticSize = Enum.AutomaticSize.None

			Tween(Wrapper, 0.2, {
				Size = UDim2.fromScale(1, 0)
			}).Completed:Wait()

			Wrapper:Destroy()
		end)
	end

	local TopBar = New("Frame", {
		BackgroundColor3 = Theme.Panel,
		Size = UDim2.new(1, 0, 0, 35)
	}, Main)
	Round(TopBar)
	table.insert(Connections, MakeDraggable(TopBar, Main))

	New("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Theme.Panel,
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 15)
	}, TopBar)

	New("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		BackgroundColor3 = Theme.Stroke,
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 1)
	}, TopBar)

	New("TextLabel", {
		Position = UDim2.fromOffset(10, 0),
		Size = UDim2.fromScale(0.5, 1),
		Text = WindowConfig.Title or "Mightness"
	}, TopBar)

	local TabHolder = New("Frame", {
		BackgroundColor3 = Theme.Panel,
		Position = UDim2.fromOffset(0, 35),
		Size = UDim2.new(0, 160, 1, -35)
	}, Main)
	Round(TabHolder)

	New("Frame", {
		BackgroundColor3 = Theme.Panel,
		Size = UDim2.new(1, 0, 0, 10)
	}, TabHolder)

	New("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Theme.Panel,
		Position = UDim2.new(1, 0, 0, 10),
		Size = UDim2.new(0, 10, 1, -10)
	}, TabHolder)

	New("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Theme.Stroke,
		Position = UDim2.fromScale(1, 0),
		Size = UDim2.new(0, 1, 1, 0)
	}, TabHolder)

	local Tabs = New("Frame", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(10, 10),
		Size = UDim2.new(1, -20, 1, -50)
	}, TabHolder)

	New("UIListLayout", {
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 10)
	}, Tabs)

	local SelectedTab = New("Frame", {
		BackgroundColor3 = Theme.Highlight,
		Position = UDim2.fromOffset(10, 39),
		Size = UDim2.fromOffset(17, 5)
	}, TabHolder)
	Round(SelectedTab, 2)

	New("ImageLabel", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = "rbxassetid://5538771868",
		ImageColor3 = Theme.Highlight,
		ImageTransparency = 0.5,
		Position = Center,
		Rotation = 180,
		Size = UDim2.fromOffset(30, 15)
	}, SelectedTab)

	local WindowHolder = New("Frame", {
		BackgroundColor3 = Theme.Panel,
		ClipsDescendants = true,
		Position = UDim2.fromOffset(175, 50),
		Size = UDim2.new(1, -190, 1, -65)
	}, Main)
	Round(WindowHolder, 5)

	New("UIStroke", {
		Color = Theme.Stroke
	}, WindowHolder)

	local RestPosition = UDim2.fromOffset(13, 5)
	local TabCount = 0
	local CurrentIndex
	local CurrentElements

	function Window:CreateTab(TabConfig)
		local Tab = {}

		TabCount += 1
		local Index = TabCount

		local TabButton = New("TextButton", {
			Size = UDim2.new(1, 0, 0, 30),
			Text = TabConfig.Name
		}, Tabs)

		local Elements = NewScroller({
			BackgroundTransparency = 1,
			Position = RestPosition,
			Size = UDim2.new(1, -13, 1, -10),
			Visible = false
		}, WindowHolder)

		New("UIPadding", {
			PaddingRight = UDim.new(0, 13)
		}, Elements)

		New("UIListLayout", {
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 8)
		}, Elements)

		local function SelectTab()
			if CurrentElements == Elements then
				return
			end

			CloseDropdown()

			local Previous = CurrentElements
			local PreviousIndex = CurrentIndex

			CurrentElements = Elements
			CurrentIndex = Index

			Elements.Visible = true

			Tween(SelectedTab, 0.2, {
				Position = UDim2.fromOffset(10, 40 * Index - 1)
			})

			if Previous then
				local Offset = WindowHolder.AbsoluteSize.Y * (Index > PreviousIndex and 1 or -1)

				Elements.Position = UDim2.fromOffset(13, 5 + Offset)

				Tween(Elements, 0.3, {
					Position = RestPosition
				})

				Tween(Previous, 0.3, {
					Position = UDim2.fromOffset(13, 5 - Offset)
				}).Completed:Connect(function(State)
					if State == Enum.PlaybackState.Completed then
						Previous.Visible = false
					end
				end)
			end
		end

		TabButton.MouseButton1Click:Connect(SelectTab)

		if Index == 1 then
			SelectTab()
		end

		function Tab:CreateSection(SectionConfig)
			local Section = New("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 34)
			}, Elements)

			New("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = Theme.Accent,
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 1)
			}, Section)

			return New("TextLabel", {
				AnchorPoint = Vector2.new(0, 1),
				Position = UDim2.new(0, 0, 1, -6),
				Size = UDim2.new(1, 0, 0, 16),
				Text = string.upper(SectionConfig.Name),
				TextColor3 = Theme.Highlight,
				TextSize = 12
			}, Section)
		end

		function Tab:CreateToggle(ToggleConfig)
			local Toggle = New("TextButton", {
				AutoButtonColor = false,
				Size = UDim2.new(1, 0, 0, 34),
				Text = ToggleConfig.Name,
				TextTransparency = ToggleConfig.CurrentValue and 0 or 0.7
			}, Elements)
			Card(Toggle)

			local Box = New("Frame", {
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = Theme.Field,
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(23, 23)
			}, Toggle)
			Round(Box, 4)

			New("UIStroke", {
				Color = Theme.RowStroke
			}, Box)

			local Checkmark = New("ImageLabel", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Image = "rbxassetid://1202184539",
				Position = Center,
				Size = UDim2.fromOffset(0, 0)
			}, Box)

			local ToggleObject = {
				CurrentValue = ToggleConfig.CurrentValue == true
			}

			local function Update()
				local On = ToggleObject.CurrentValue
				local Size = On and 16 or 0

				Tween(Box, 0.3, {
					BackgroundColor3 = On and Theme.Accent or Theme.Field
				})

				Tween(Toggle, 0.3, {
					TextTransparency = On and 0 or 0.7
				})

				Tween(Checkmark, On and 0.25 or 0.15, {
					Size = UDim2.fromOffset(Size, Size)
				}, nil, On and Enum.EasingDirection.Out or Enum.EasingDirection.In)
			end

			function ToggleObject:Set(Value)
				ToggleObject.CurrentValue = Value == true
				Update()

				if ToggleConfig.Callback then
					ToggleConfig.Callback(ToggleObject.CurrentValue)
				end
			end

			Toggle.MouseEnter:Connect(function()
				Tween(Toggle, 0.15, {
					BackgroundColor3 = Theme.RowHover
				})
			end)

			Toggle.MouseLeave:Connect(function()
				Tween(Toggle, 0.15, {
					BackgroundColor3 = Theme.Row
				})
			end)

			Toggle.MouseButton1Click:Connect(function()
				ToggleObject:Set(not ToggleObject.CurrentValue)
			end)

			Update()
			Register(TabConfig.Name, ToggleConfig, ToggleObject, "CurrentValue")

			return ToggleObject
		end

		function Tab:CreateSlider(SliderConfig)
			local Min, Max = table.unpack(SliderConfig.Range or {0, 100})
			local Increment = math.max(SliderConfig.Increment or 1, 1)
			local CircleSize = 12

			local Slider = New("TextLabel", {
				Size = UDim2.new(1, 0, 0, 48),
				Text = SliderConfig.Name,
				TextYAlignment = Enum.TextYAlignment.Top
			}, Elements)
			Card(Slider, 8, 11)

			local ValueLabel = New("TextLabel", {
				AnchorPoint = Vector2.new(1, 0),
				Position = UDim2.fromScale(1, 0),
				Size = UDim2.fromScale(0.5, 1),
				TextColor3 = Theme.Highlight,
				TextXAlignment = Enum.TextXAlignment.Right,
				TextYAlignment = Enum.TextYAlignment.Top
			}, Slider)

			local Bar = New("Frame", {
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = Theme.Field,
				Position = UDim2.fromScale(0, 1),
				Size = UDim2.new(1, 0, 0, 5)
			}, Slider)
			Round(Bar, 2)

			local Progress = New("Frame", {
				BackgroundColor3 = Theme.Accent,
				Size = UDim2.fromScale(0, 1)
			}, Bar)
			Round(Progress, 2)

			local Circle = New("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundColor3 = Color3.new(1, 1, 1),
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(CircleSize, CircleSize)
			}, Progress)
			Round(Circle)

			local function Snap(Raw)
				return math.clamp(
					Min + math.floor((Raw - Min) / Increment + 0.5) * Increment,
					Min,
					Max
				)
			end

			local SliderObject = {
				CurrentValue = Snap(SliderConfig.CurrentValue or Min)
			}

			local function Commit(Value, Force)
				local Changed = Value ~= SliderObject.CurrentValue
				local Percentage = (Value - Min) / (Max - Min)

				SliderObject.CurrentValue = Value
				ValueLabel.Text = tostring(Value)

				Tween(Progress, 0.12, {
					Size = UDim2.new(Percentage, CircleSize / 2 - CircleSize * Percentage, 1, 0)
				})

				if (Changed or Force) and SliderConfig.Callback then
					SliderConfig.Callback(Value)
				end
			end

			function SliderObject:Set(Value)
				Commit(Snap(Value), true)
			end

			local function FromInput(Input)
				Commit(Snap(Min + (Max - Min)
					* (Input.Position.X - Bar.AbsolutePosition.X - CircleSize / 2)
					/ (Bar.AbsoluteSize.X - CircleSize)), false)
			end

			table.insert(Connections, OnDrag(Slider, FromInput, FromInput))

			Commit(SliderObject.CurrentValue, false)
			Register(TabConfig.Name, SliderConfig, SliderObject, "CurrentValue")

			return SliderObject
		end

		function Tab:CreateDropdown(DropdownConfig)
			local OptionsWidth = 140
			local OptionHeight = 30
			local MaxVisibleOptions = 6
			local Multiple = DropdownConfig.MultipleOptions == true
			local OptionList = table.clone(DropdownConfig.Options or {})
			local OptionButtons = {}

			local DropdownObject = {}

			local Dropdown = New("TextLabel", {
				Size = UDim2.new(1, 0, 0, 34),
				Text = DropdownConfig.Name
			}, Elements)
			Card(Dropdown)

			local Box = New("TextButton", {
				AnchorPoint = Vector2.new(1, 0.5),
				AutoButtonColor = false,
				BackgroundColor3 = Theme.Field,
				BackgroundTransparency = 0,
				Position = UDim2.fromScale(1, 0.5),
				Size = UDim2.fromOffset(100, 24),
				Text = ""
			}, Dropdown)
			Round(Box, 4)

			New("UIStroke", {
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
				Color = Theme.RowStroke
			}, Box)

			local Selected = New("TextLabel", {
				Size = UDim2.fromScale(1, 1),
				TextTruncate = Enum.TextTruncate.AtEnd
			}, Box)

			New("UIPadding", {
				PaddingLeft = UDim.new(0, 5),
				PaddingRight = UDim.new(0, 25)
			}, Selected)

			New("ImageLabel", {
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundTransparency = 1,
				Image = "rbxassetid://11552476728",
				Position = UDim2.new(1, -5, 0.5, 0),
				Size = UDim2.fromOffset(15, 15)
			}, Box)

			local Options = NewScroller({
				BackgroundColor3 = Theme.Field,
				Visible = false
			}, Main)
			Round(Options, 3)

			New("UIListLayout", {
				SortOrder = Enum.SortOrder.LayoutOrder
			}, Options)

			New("UIPadding", {
				PaddingLeft = UDim.new(0, 10)
			}, Options)

			local function FullHeight()
				return math.min(#OptionList, MaxVisibleOptions) * OptionHeight
			end

			local function PositionOptions()
				local Position = Box.AbsolutePosition
				local Height = FullHeight()
				local Y = Position.Y + Box.AbsoluteSize.Y + 7

				if Y + Height > Overlay.AbsoluteSize.Y then
					Y = Position.Y - 7 - Height
				end

				Options.Position = UDim2.fromOffset(
					Position.X + Box.AbsoluteSize.X - OptionsWidth - Main.AbsolutePosition.X,
					Y - Main.AbsolutePosition.Y
				)
			end

			local function Show()
				CloseDropdown()

				if #OptionList > 0 then
					PositionOptions()

					if not Options.Visible then
						Options.Size = UDim2.new(Options.Size.X, UDim.new())
					end

					Options.Visible = true
					Slide(Options, FullHeight())
					Elements.ScrollingEnabled = false
					OpenBox = Box
					OpenOptions = Options
					OpenElements = Elements
				end
			end

			local function Apply(Values)
				local Chosen = {}

				for _, OptionName in type(Values) == "table" and Values or {Values} do
					if table.find(OptionList, OptionName) and not table.find(Chosen, OptionName) then
						table.insert(Chosen, OptionName)
					end
				end

				if not Multiple then
					Chosen = {Chosen[1]}
				end

				DropdownObject.CurrentOption = Chosen
				Selected.Text = #Chosen > 0 and table.concat(Chosen, ", ") or "None"

				for OptionName, Button in OptionButtons do
					Button.TextColor3 = table.find(Chosen, OptionName) and Theme.Highlight or Theme.Text
				end
			end

			local function Fire()
				if DropdownConfig.Callback then
					DropdownConfig.Callback(DropdownObject.CurrentOption)
				end
			end

			function DropdownObject:Set(Values)
				Apply(Values)
				Fire()
			end

			local function Build()
				for _, Button in OptionButtons do
					Button:Destroy()
				end

				table.clear(OptionButtons)

				Options.Size = UDim2.fromOffset(OptionsWidth, FullHeight())

				for _, OptionName in OptionList do
					local Button = New("TextButton", {
						Size = UDim2.new(1, 0, 0, OptionHeight),
						Text = OptionName
					}, Options)

					Button.MouseButton1Click:Connect(function()
						if Multiple then
							local Chosen = table.clone(DropdownObject.CurrentOption)
							local Found = table.find(Chosen, OptionName)

							if Found then
								table.remove(Chosen, Found)
							else
								table.insert(Chosen, OptionName)
							end

							DropdownObject:Set(Chosen)
						else
							DropdownObject:Set(OptionName)
							CloseDropdown()
						end
					end)

					OptionButtons[OptionName] = Button
				end
			end

			function DropdownObject:Refresh(NewOptions)
				OptionList = table.clone(NewOptions or {})
				Build()

				local Previous = #DropdownObject.CurrentOption
				Apply(DropdownObject.CurrentOption)

				if #DropdownObject.CurrentOption ~= Previous then
					Fire()
				end

				if OpenOptions == Options then
					Show()
				end
			end

			Build()
			Apply(DropdownConfig.CurrentOption)

			Box.MouseButton1Click:Connect(function()
				if OpenOptions == Options then
					CloseDropdown()
				else
					Show()
				end
			end)

			Register(TabConfig.Name, DropdownConfig, DropdownObject, "CurrentOption")

			return DropdownObject
		end

		function Tab:CreateButton(ButtonConfig)
			local Button = New("TextButton", {
				AutoButtonColor = false,
				BackgroundColor3 = Theme.Accent,
				BackgroundTransparency = 0,
				Size = UDim2.new(1, 0, 0, 34),
				Text = ButtonConfig.Name,
				TextXAlignment = Enum.TextXAlignment.Center
			}, Elements)
			Round(Button, 7)

			local Scale = New("UIScale", {}, Button)
			local Hovering = false
			local Pressing = false

			local function Update()
				Tween(Button, 0.15, {
					BackgroundColor3 = Pressing and Theme.AccentPress
						or Hovering and Theme.AccentHover
						or Theme.Accent
				})

				Tween(Scale, Pressing and 0.08 or 0.2, {
					Scale = Pressing and 0.97 or 1
				}, Pressing and Enum.EasingStyle.Quad or Enum.EasingStyle.Back)
			end

			Button.MouseEnter:Connect(function()
				Hovering = true
				Update()
			end)

			Button.MouseLeave:Connect(function()
				Hovering = false
				Pressing = false
				Update()
			end)

			Button.InputBegan:Connect(function(Input)
				if IsPress(Input) then
					Pressing = true
					Update()
				end
			end)

			Button.InputEnded:Connect(function(Input)
				if IsPress(Input) then
					Pressing = false
					Update()
				end
			end)

			Button.MouseButton1Click:Connect(ButtonConfig.Callback)

			return Button
		end

		function Tab:CreateLabel(LabelConfig)
			local Label = New("TextLabel", {
				Font = Enum.Font.Gotham,
				Size = UDim2.new(1, 0, 0, 30),
				Text = LabelConfig.Name,
				TextSize = 13,
				TextTransparency = 0.35,
				TextWrapped = true
			}, Elements)

			return {
				Set = function(_, Text)
					Label.Text = tostring(Text)
				end
			}
		end

		return Tab
	end

	function Window:SaveConfiguration()
		local Data = {}

		for Key, Entry in Registry do
			Data[Key] = Entry.Object[Entry.Field]
		end

		return pcall(function()
			if not isfolder(ConfigFolder) then
				makefolder(ConfigFolder)
			end

			writefile(ConfigPath, HttpService:JSONEncode(Data))
		end)
	end

	function Window:ResetConfiguration()
		for _, Entry in Registry do
			Entry.Object:Set(Entry.Default)
		end
	end

	function Window:Destroy()
		for _, Entry in Registry do
			pcall(Entry.Object.Set, Entry.Object, Entry.Default)
		end

		for _, Connection in Connections do
			Connection:Disconnect()
		end

		ScreenGui:Destroy()
	end

	task.defer(pcall, function()
		local Data = HttpService:JSONDecode(readfile(ConfigPath))

		for Key, Entry in Registry do
			if Data[Key] ~= nil then
				pcall(Entry.Object.Set, Entry.Object, Data[Key])
			end
		end
	end)

	Environment.UiLibraryWindow = Window

	return Window
end

return Library
