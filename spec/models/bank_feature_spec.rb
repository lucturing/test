# == Schema Information
#
# Table name: bank_features
#
#  id                 :bigint           not null, primary key
#  activated_at       :datetime
#  name               :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  account_id         :integer          not null
#  admin_overrider_id :integer
#
# Indexes
#
#  index_bank_features_on_account_id_and_name  (account_id,name) UNIQUE
#  index_bank_features_on_activated_at         (activated_at)
#
require 'rails_helper'

RSpec.describe BankFeature, type: :model do
  let(:account) { create(:account) }
  let(:subject) { account.bank_features.first }

  describe 'validations' do
    context 'name validation' do
      let(:subject) { build(:bank_feature) }
      it 'stops persisting if the name is invalid' do
        subject.name = 'blah'
        expect(subject.save).to eq false
        expect(subject.persisted?).to eq false
      end
    end
  end

  describe '#enable!' do
    before { subject.update(activated_at: nil) }

    it 'sets the activated_at' do
      expect(subject.activated_at).to eq nil
      subject.enable!
      expect(subject.activated_at).to_not eq nil
    end

    it 'doesnt change if its been admin override' do
      subject.enable!
      subject.disable!(admin: create(:admin))
      expect(subject.active?).to eq false
      expect(subject.overriden?).to eq true
      expect { subject.enable! }.to_not change(subject, :activated_at)
    end

    it 'changes when its been admin overriden if forced' do
      subject.disable!(admin: create(:admin))
      expect { subject.enable!(skip_override: true) }.to change(
        subject,
        :activated_at
      )
    end
  end

  describe '#disable!' do
    before { subject.enable! }

    it 'sets the activated_at to nil' do
      expect(subject.activated_at).to_not eq nil
      subject.disable!
      expect(subject.activated_at).to eq nil
    end

    it 'sets the overrider if provided' do
      expect(subject.admin_overrider).to eq nil
      subject.disable!(admin: create(:admin))
      expect(subject.admin_overrider).to_not eq nil
    end

    it 'doesnt change if its been admin override' do
      subject.disable!
      subject.enable!(admin: create(:admin))
      expect { subject.disable! }.to_not change(subject, :activated_at)
    end

    it 'changes when its been admin overriden if forced' do
      subject.disable!
      subject.enable!(admin: create(:admin))
      expect { subject.disable!(skip_override: true) }.to change(
        subject,
        :activated_at
      )
    end
  end

  describe '#overriden?' do
    it 'returns true if its overriden' do
      subject.admin_overrider = create(:admin)
      expect(subject.overriden?).to eq true
    end

    it 'returns false if its not overriden' do
      expect(subject.overriden?).to eq false
    end
  end
end
