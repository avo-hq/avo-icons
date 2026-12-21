module Avo
  module Icons
    class Configuration
      attr_accessor :custom_paths

      def initialize
        @custom_paths = []
      end

      def add_path(path)
        @custom_paths << path
      end
    end
  end
end
