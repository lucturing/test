module Transactions
  class GoalAdjuster
    attr_reader :tx, :goal

    def initialize(tx:, goal:)
      @tx = tx
      @goal = goal
    end

    def apply; end

    def revert; end
  end
end
