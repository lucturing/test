require 'rails_helper'

RSpec.describe Limits::Sync do
  let(:card) { create(:card, :activated, tp_id: 'abc123', :with_limit) }
  let(:lr) { card.limit_restrictions.find_by(period: :day)}
  let(:subject) { described_class.new(limit_restriction: lr) }

  describe '#process' do
    it 'makes the correct call to TP'
    it 'sets the sync timestamp'
  end
end
