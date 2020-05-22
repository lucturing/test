module Transfers
  class NetworkHandler
    attr_reader :network_transfer

    delegate :source_type, :target_type, to: :network_transfer

    def initialize(network_transfer:)
      @network_transfer = network_transfer
    end

    def process
      if source_type == 'Goal' && target_type == 'Goal'
        Handlers::GoalTransfer.new(network_transfer: network_transfer).process
      else
        raise NotImplementedError.new(
                "Transfer handler for #{source_type} source and #{
                  target_type
                } target is not implemented"
              )
      end
    end
  end
end
