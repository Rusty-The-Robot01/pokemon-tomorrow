# Pokémon Essentials v22 - based on the supplied UI scripts.
module NexodeonPause
  ROOT = 'Graphics/UI/Nexodeon Pause Menu/'
  COLUMNS = 3
  PER_PAGE = 9
  ICONS = [:pokedex, :party, :bag, :pokegear, :town_map, :trainer_card,
           :save, :options, :debug, :quit_game]
  LABELS = { :pokedex => 'Dex', :party => 'Party', :bag => 'Bag',
             :pokegear => 'Gear', :town_map => 'Map', :trainer_card => 'ID',
             :save => 'Save', :options => 'Opt.', :debug => 'Dev', :quit_game => 'Quit' }
  DESCRIPTIONS = { :pokedex => 'View Pokémon you have discovered.',
    :party => 'Check your Pokémon and their moves.', :bag => 'View and use your items.',
    :pokegear => 'Open your Pokégear.', :town_map => 'View the region map.',
    :trainer_card => 'View your Trainer Card.', :save => 'Save your adventure.',
    :options => 'Change game settings.', :debug => 'Open development tools.',
    :quit_game => 'Return to the title screen.' }
  def self.page(index); index / PER_PAGE; end
  def self.flip(index, count, delta)
    target = page(index) + delta
    return index if target < 0 || target * PER_PAGE >= count
    return target * PER_PAGE
  end
  def self.move(index, count, direction)
    return index if count <= 0
    base = page(index) * PER_PAGE
    slot = index - base
    n = [count - base, PER_PAGE].min
    target = slot

    case direction
    when :left
      if slot % COLUMNS == 0
       return flip(index, count, -1)
      end
      target -= 1

    when :right
      if slot % COLUMNS == COLUMNS - 1 || slot + 1 >= n
        return flip(index, count, 1)
      end
      target += 1

    when :up
      target -= COLUMNS if slot >= COLUMNS

    when :down
      target += COLUMNS if slot + COLUMNS < n
    end

    return (target >= 0 && target < n) ? base + target : index
  end
end

class UI::NexodeonPauseMenuVisuals < UI::PauseMenuVisuals
  def initialize
    @index = 0
    @ids = []
    @names = []
    @menu_visible = false
    super
  end

  def initialize_overlay; end

  def initialize_sprites
    # Keep native location and special-event information windows.
    super
    @sprites[:commands].dispose
    @sprites.delete(:commands)
    @phone_x = Graphics.width - 192 - 4
    @phone_y = (Graphics.height - 376) / 2
    add_icon_sprite(:phone, @phone_x, @phone_y, NexodeonPause::ROOT + 'phone')
    @sprites[:phone].z = 100
    add_icon_sprite(:wallpaper, @phone_x + 19, @phone_y + 51, NexodeonPause::ROOT + 'wallpaper')
    @sprites[:wallpaper].z = 101
    add_overlay(:overlay, 192, 376)
    @sprites[:overlay].x = @phone_x
    @sprites[:overlay].y = @phone_y
    @sprites[:overlay].z = 110
    @sprites[:help] = Window_UnformattedTextPokemon.newWithSize('', 0, 0, @phone_x - 4, 96, @viewport)
    @sprites[:help].z = 100
    @sprites[:help].y = Graphics.height - 96
    [:button, :cursor].each do |key|
      @bitmaps[key] = AnimatedBitmap.new(NexodeonPause::ROOT + key.to_s)
    end
    (NexodeonPause::ICONS + [:generic]).each do |key|
      @bitmaps[key] = AnimatedBitmap.new(NexodeonPause::ROOT + 'Icons/' + key.to_s)
    end
    hide_menu
  end

  def index; @index; end

  def set_commands(commands)
    previous = @ids[@index] || $game_temp.instance_variable_get(:@nexodeon_last_command)
    @ids = commands[0].dup
    @names = commands[1].dup
    @index = @ids.index(previous) || [[$game_temp.menu_last_choice || 0, 0].max, [@ids.length - 1, 0].max].min
    show_menu
    refresh
  end

  def show_menu
    @menu_visible = true
    [:phone, :wallpaper, :overlay].each { |key| @sprites[key].visible = true }
    @sprites[:help].visible = !@info_text_visible
    @sprites[:info_text].visible = @info_text_visible
  end

  def hide_menu
    @menu_visible = false
    [:phone, :wallpaper, :overlay, :help, :info_text].each { |key| @sprites[key].visible = false if @sprites[key] }
  end

  def show_info(text)
    super
    @sprites[:info_text].width = [@sprites[:info_text].width, @phone_x - 4].min
    @sprites[:help].visible = false
    @sprites[:info_text].visible = @menu_visible
  end

  def refresh
    return if !@sprites[:overlay]
    bitmap = @sprites[:overlay].bitmap
    bitmap.clear
    pbSetSmallFont(bitmap)
    # Decorative signal and battery indicators; clock uses local system time.
    draw_text(Time.now.strftime('%H:%M'), 23, 61, theme: :white)
    4.times do |i|
      bitmap.fill_rect(133 + i * 4, 73 - (i + 1) * 3, 3, (i + 1) * 3, Color.new(244, 230, 206))
    end
    bitmap.fill_rect(151, 62, 17, 10, Color.new(244, 230, 206))
    bitmap.fill_rect(153, 64, 13, 6, Color.new(27, 87, 86))
    bitmap.fill_rect(154, 65, 11, 4, Color.new(244, 230, 206))
    bitmap.fill_rect(168, 65, 2, 4, Color.new(244, 230, 206))
    page = NexodeonPause.page(@index)
    start = page * NexodeonPause::PER_PAGE
    @ids.slice(start, NexodeonPause::PER_PAGE).to_a.each_with_index do |id, slot|
      x = 22 + (slot % 3) * 51
      y = 112 + (slot / 3) * 64
      bitmap.blt(x, y, @bitmaps[:button].bitmap, Rect.new(0, 0, 46, 46))
      icon = @bitmaps[id] || @bitmaps[:generic]
      bitmap.blt(x + 7, y + 7, icon.bitmap, Rect.new(0, 0, 32, 32))
      bitmap.blt(x, y, @bitmaps[:cursor].bitmap, Rect.new(0, 0, 46, 46)) if start + slot == @index
      label = NexodeonPause::LABELS[id] ? _INTL(NexodeonPause::LABELS[id]) : @names[start + slot].to_s
      # Fit within a single cell, including long third-party labels.
      while label.length > 1 && bitmap.text_size(label).width > 49
        label = label[0...-1]
      end
      draw_text(label, x + 23, y + 46, align: :center, theme: :white)
    end
    pages = (@ids.length + 8) / 9
    if pages > 1
      if pages <= 15
        pages.times do |i|
          x = 97 - (pages * 9 - 3) / 2 + i * 9
          color = i == page ? Color.new(232, 216, 181) : Color.new(82, 123, 118)
          bitmap.fill_rect(x + 1, 307, 3, 5, color)
          bitmap.fill_rect(x, 308, 5, 3, color)
        end
      else
        draw_text("#{page + 1}/#{pages}", 97, 307, align: :center, theme: :white)
      end
    end
    id = @ids[@index]
    description = NexodeonPause::DESCRIPTIONS[id]
    @sprites[:help].text = description ? _INTL(description) : @names[@index].to_s
  end

  def refresh_on_index_changed(old_index)
    refresh
  end

  def update_input
    if Input.trigger?(Input::BACK) || Input.trigger?(Input::ACTION)
      remember_selection
      return :quit
    end
    if Input.trigger?(Input::USE) && @ids[@index]
      remember_selection
      return @ids[@index]
    end
    old = @index
    if Input.trigger?(Input::QUICK_UP)
      @index = NexodeonPause.flip(@index, @ids.length, -1)
    elsif Input.trigger?(Input::QUICK_DOWN)
      @index = NexodeonPause.flip(@index, @ids.length, 1)
    else
      { Input::UP => :up, Input::DOWN => :down, Input::LEFT => :left, Input::RIGHT => :right }.each do |key, direction|
        next unless Input.repeat?(key)
        @index = NexodeonPause.move(@index, @ids.length, direction)
        break
      end
    end
    pbPlayCursorSE if old != @index
    return nil
  end

  def remember_selection
    $game_temp.menu_last_choice = @index
    $game_temp.instance_variable_set(:@nexodeon_last_command, @ids[@index])
  end
end

class UI::PauseMenu
  def initialize_visuals
    @visuals = UI::NexodeonPauseMenuVisuals.new
    @visuals.set_commands(@commands)
    show_info
  end
end

MenuHandlers.add(:pause_menu, :town_map, {
  "name"      => _INTL("Town Map"),
  "order"     => 41,
  "condition" => proc { next $bag.has?(:TOWNMAP) },
  "effect"    => proc { |menu|
    pbPlayDecisionSE
    pbFadeOutIn do
      town_map_screen = UI::TownMap.new
      town_map_screen.main
      ret = town_map_screen.result
      $game_temp.fly_destination = ret if ret
      ($game_temp.fly_destination) ? menu.silent_end_screen : menu.refresh
    end
    next pbFlyToNewLocation
  }
})

