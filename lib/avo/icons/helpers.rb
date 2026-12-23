module Avo
  module Icons
    module Helpers
      def svg(file_name, **args)
        return if file_name.blank?

        file_name = "#{file_name}.svg" unless file_name.end_with? ".svg"

        # inline_svg reads the file and runs a Nokogiri transform on every call, so reuse the markup
        # once code stops reloading. `aria: true` makes inline_svg generate random ids, which must differ per render.
        return avo_icons_render_svg(file_name, **args) if !Rails.application.config.cache_classes || args[:aria]

        # A copy, so a caller appending to the result cannot change the cached markup.
        Avo::Icons.fetch_rendered_svg([ file_name, args ]) { avo_icons_render_svg(file_name, **args) }.dup
      end

      private

      # Prefixed because view helpers share one namespace with the host app: Jumpstart Pro's
      # ApplicationHelper ships a public `render_svg` that shadowed this one.
      def avo_icons_render_svg(file_name, **args)
        with_asset_finder(Avo::Icons::SvgFinder) do
          inline_svg file_name, **args
        end
      end

      # Only lookups made through #svg (the asset finder thread-local) get our placeholder; host calls to inline_svg
      # keep its own. https://github.com/jamesmartin/inline_svg/blob/main/lib/inline_svg/action_view/helpers.rb#L61
      def placeholder(filename)
        return avo_missing_svg_placeholder(filename) if Thread.current[:inline_svg_asset_finder] == Avo::Icons::SvgFinder
        return super if defined?(super)

        # Direct calls outside a full ActionView helper chain have no super: mirror inline_svg's default shape only,
        # without its svg_not_found_css_class or the extension hint.
        escaped_filename = ERB::Util.html_escape_once(filename.to_s)
        "<svg><!-- SVG file not found: '#{escaped_filename}' --></svg>".html_safe
      end

      # The loud debug glyph rendered when an Avo icon lookup misses.
      def avo_missing_svg_placeholder(filename)
        css_class = "avo-missing-svg"
        escaped_filename = ERB::Util.html_escape_once(filename.to_s)
        missing_icon = '<svg xmlns="http://www.w3.org/2000/svg" width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" class="icon icon-tabler icons-tabler-outline icon-tabler-ice-cream-off"><path stroke="none" d="M0 0h24v24H0z" fill="none" /><path d="M12 21.5v-4.5" /><path d="M8 8v9h8v-1m0 -4v-5a4 4 0 0 0 -7.277 -2.294" /><path d="M8 10.5l1.74 -.76m2.79 -1.222l3.47 -1.518" /><path d="M8 14.5l4.488 -1.964" /><path d="M3 3l18 18" /></svg>'
        "<div data-tippy='tooltip' class='#{css_class}' style='width: 2rem; height: 2rem; color: #ef4444;' title='SVG file not found: #{escaped_filename}'><!-- SVG file not found: '#{escaped_filename}' -->#{missing_icon}</div>".html_safe
      end

      # Restores the previous finder even if the block raises, as #placeholder keys off it. Adapted from inline_svg:
      # https://github.com/jamesmartin/inline_svg/blob/main/lib/inline_svg/action_view/helpers.rb#L76
      def with_asset_finder(asset_finder)
        previous_asset_finder = Thread.current[:inline_svg_asset_finder]
        Thread.current[:inline_svg_asset_finder] = asset_finder

        yield
      ensure
        Thread.current[:inline_svg_asset_finder] = previous_asset_finder
      end
    end
  end
end
