require 'rails_helper'

RSpec.describe Limits::Creator do
  let(:account) { create(:account) }
  let(:user) { account.users.first }

  let(:params) do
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

  let(:subject) { described_class.new(creator: user, params: params) }

  describe '#new' do
    it 'requires arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end

    it 'builds the limit restriction' do
      expect(subject.limit_restriction).to be_a LimitRestriction
      expect(subject.errors).to eq []
      expect(subject.limit_restriction.creator_id).to eq user.id
      expect(subject.limit_restriction.limit_type).to eq params.limit_type
      expect(subject.limit_restriction.limited_object_id).to eq(
        params.limited_object_id
      )
      expect(subject.limit_restriction.limited_object_type).to eq(
        params.limited_object_type
      )
      expect(subject.limit_restriction.period).to eq(params.period)
      expect(subject.limit_restriction.amount_in_cents).to eq(
        params.amount_in_cents
      )
      expect(subject.limit_restriction.activate_on).to eq(
        params.activate_on.to_date
      )
      expect(subject.limit_restriction.deactivate_on).to eq(
        params.deactivate_on.to_date
      )
    end
  end

  describe '#create' do
    it 'calls process on limit activator service object and activates the limit' do
      activator =
        Limits::Activator.new(
          params: params,
          limit_restriction: subject.limit_restriction,
          limited_object: subject.limit_restriction.limited_object
        )
      allow(activator).to receive(:process).at_least(1).times.and_return(true)
    end
  end
end
