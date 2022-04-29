%w[
  2218
  1890
  3031
  2289
  2035
  3659
  3295
  3648
  1679
  2873
  1994
  4259
  4453
  4398
  1605
  4254
  3843
  3667
  2233
  4023
  2280
  3971
  4466
  2923
  4376
  2349
  2390
  1832
  3839
  4188
  1154
  1167
  4676
  4886
  3146
  2011
].map do |account_id|
  a = Account.find(account_id)
  a.update(
    zeta_locked_at: Time.current,
    lock_type: 'hard',
    lock_reason: '4/29 loss reserve TP issue'
  )
  SystemLog.create(
    context: 'warn',
    event: 'account_locked',
    message: 'Account has been locked',
    object: a,
    data: {
      lock_type: 'hard',
      lock_reason: '4/29 loss reserve TP issue'
    }
  )
  a.users.map do |user|
    user.update(locked_at: Time.current, locked_by: Admin.system_account)
  end

  a
    .cards
    .activated
    .map do |card|
      Cards::Updater
        .new(card: card, user: card.user)
        .update_status(new_status: 'suspended', skip_notification: true)
      card.update(locked_by_account_at: Time.current)

      SystemLog.create(
        context: 'warn',
        event: 'card_suspended',
        message: 'Card suspended from account lock',
        object: card
      )
    end
end
