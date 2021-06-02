require 'rails_helper'

RSpec.describe Limits::Activator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:limited_object) { create(:card, account: account) }

  let(:params) do
    OpenStruct.new(
      limit_type: 'spend',
      limited_object: limited_object,
      period: 'day',
      amount_in_cents: 120_000,
      activate_on: Time.now,
      deactivate_on: '2021-08-01'
    )
  end

  let(:limit_restriction) do
    LimitRestriction.new(
      creator: user,
      creator_notes: 'hi',
      limited_object: limited_object,
      limit_type: params.limit_type,
      amount_in_cents: params.amount_in_cents,
      period: params.period,
      activate_on: params.activate_on,
      deactivate_on: params.deactivate_on
    )
  end

  let(:subject) do
    described_class.new(params: params, limit_restriction: limit_restriction)
  end

  describe '#new' do
    it 'requires arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'activates the limit with valid params' do
      activator =
        Limits::Activator.new(
          params: params, limit_restriction: limit_restriction
        )
      expect(limit_restriction.activated_at).to eq nil
      activator.process
      expect(activator.errors).to eq []
      expect(limit_restriction.activated_at).to_not eq nil
    end
  end
end
