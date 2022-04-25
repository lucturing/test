module Limits
  class Sync
    attr_reader :limit_restriction

    def initialize(limit_restriction:)
      @limit_restriction = limit_restriction
    end

    def process; end
  end
end
