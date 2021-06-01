require 'rails_helper'

RSpec.describe Limits::Activator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let!(:params) do
    OpenStruct.new(
      limit_type: 'spend',
      limited_object_type: 'Card',
      limited_object_id: 1234,
      period: 'day',
      amount_in_cents: 120_000,
      activate_on: '2021-06-01',
      deactivate_on: '2021-08-01'
    )
  end

  let!(:limited_object) do
    params.limited_object_type.constantize.find_by(id: params.limited_object_id)
  end

  let!(:limit_restriction) do
    LimitRestriction.new(
      creator: user,
      creator_notes: 'hi',
      limited_object: limited_object,
      limited_object_type: params.limited_object_type,
      limited_object_id: params.limited_object_id,
      limit_type: params.limit_type,
      amount_in_cents: params.amount_in_cents,
      period: params.period,
      activate_on: params.activate_on,
      deactivate_on: params.deactivate_on
    )
  end

  let!(:subject) do
    described_class.new(
      params: params,
      limit_restriction: limit_restriction,
      limited_object: limited_object
    )
  end

  describe '#new' do
    it 'requires arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'activates the limit' do
      activator =
        Limits::Activator.new(
          params: params,
          limit_restriction: limit_restriction,
          limited_object: limited_object
        )
      expect(limit_restriction.activated_at).to eq nil
      activator.process
      # binding.pry
      expect(activator.errors).to eq []
      expect(limit_restriction.activated_at).to_not eq nil
    end
  end
end
