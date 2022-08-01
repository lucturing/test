module Tiers
  class Qualifier
    attr_reader :tier, :obj, :opts

    def initialize(tier:, obj:, opts: {})
      @tier = tier.to_s
      @obj = obj
      @opts = opts
    end

    def process
      return unless qualifier

      qualifier&.qualifies? ? enabler.process : disabler.process
    end

    def qualifier
      @qualifier ||=
        if tier == 'direct_deposit'
          Qualifers::DirectDeposit.new(obj: obj, opts: opts)
        end
    end

    def enabler
      @enabler ||=
        if tier == 'direct_deposit'
          Enablers::DirectDeposit.new(obj: obj, opts: opts)
        end
    end

    def enabler
      @enabler ||=
        if tier == 'direct_deposit'
          Disablers::DirectDeposit.new(obj: obj, opts: opts)
        end
    end
  end
end
