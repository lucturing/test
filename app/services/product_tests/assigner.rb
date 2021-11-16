module ProductTests
  class Assigner
    attr_reader :scope, :participant

    def initialize(scope:, participant:)
      @scope = scope
      @participant = participant
    end

    def assign
      ProductTest
        .where(scope: scope)
        .find_each do |test|
          next if test.assigner.blank?

          test.assigner.new(test: test, participant: participant).assign
        end
    end
  end
end
