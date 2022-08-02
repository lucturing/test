module Tiers
  class Manager
    DD_TIER = 'direct_deposit'
    attr_reader :tier, :obj, :opts

    def initialize(tier:, obj:, opts: {})
      @tier = tier.to_s
      @obj = obj
      @opts = opts
    end

    def process
      unless qualifier
        raise NotImplementedError.new("#{tier} does not have a valid qualifier")
      end
      qualifier&.qualifies? ? enabler.process : disabler.process
    end

    def qualifier
      @qualifier ||=
        if tier == 'direct_deposit'
          Tiers::Qualifiers::DirectDeposit.new(obj: obj, opts: opts)
        end
    end

    def enabler
      @enabler ||=
        if tier == 'direct_deposit'
          Tiers::Enablers::DirectDeposit.new(obj: obj, opts: opts)
        end
    end

    def disabler
      @enabler ||=
        if tier == 'direct_deposit'
          Tiers::Disablers::DirectDeposit.new(obj: obj, opts: opts)
        end
    end
  end
end
