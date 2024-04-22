module Companions
  class Updater
    attr_reader :companion, :data, :errors

    def initialize(companion:, data:)
      @companion = companion
      @data = OpenStruct.new(data)
      @errors = []
    end

    def process; end
  end
end
