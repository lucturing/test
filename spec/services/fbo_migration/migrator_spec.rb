require 'rails_helper'

RSpec.describe FboMigration::Migrator do
  let(:user) { create :user }
  subject { described_class.new(user: user, action: action) }

  describe 'settings migration' do
    let(:action) { described_class::MIGRATE_SETTINGS }
    pending
  end

  describe 'funding migration' do
    let(:action) { described_class::MIGRATE_FUNDING }
    pending
  end

  describe 'move money' do
    let(:action) { described_class::MOVE_MONEY }
    pending
  end

  describe 'unknown' do
    let(:action) { 'lolwat' }

    it 'raises an error' do
      expect { subject.process }.to raise_error(
        described_class::Error,
        "Don't know how to perform action lolwat"
      )
    end
  end
end
