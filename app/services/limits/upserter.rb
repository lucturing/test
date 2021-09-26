module Limits
  class Upserter
    attr_reader :limited_object, :context

    def initialize(limited_object:, context: nil)
      @limited_object = limited_object
    end

    def process
      upserter =
        if limited_object.is_a?(Account)
          Limits::Upserters::Account
        elsif limited_object.is_a?(Card)
          Limits::Upserters::Card
        else
          nil
        end

      if upserter
        upserter.new(obj: limited_object, context: context).process
      else
        handle_unsupported
      end
    end

    def handle_card
      true
    end

    def handle_unsupported
      ErrorLog.create(
        location: "#{self.class}#process",
        message: "#{limited_object.class} is not supported for limits",
        data: {
          limited_object_class: limited_object.class,
          limited_object_id: limited_object.id
        }
      )
    end
  end
end
