module ProductTests
  class Assigner
    attr_reader :scope, :participant

    def initialize(scope:, participant:)
      @scope = scope
      @participant = participant
    end

    def process
      RedisMutex.with_lock(
        "#{self.class.name}.process.#{participant.class.name}.#{participant.id}"
      ) do
        ProductTest
          .active
          .where(scope: scope)
          .each do |test|
            next if test.assigner.blank?
            next if participant.product_tests.include?(test)

            test.assigner.new(test: test, participant: participant).assign
          end
      rescue RedisMutex::LockError
        nil
      end
    end
  end
end
