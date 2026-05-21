default_password = ENV.fetch("SEED_DEFAULT_PASSWORD", "Password123!")

seed_users = [
  { name: "Admin", email: "admin@local.test", role: :admin },
  { name: "Agent", email: "agent@local.test", role: :agent },
  { name: "Customer", email: "customer@local.test", role: :customer }
]

seed_users.each do |attrs|
  user = User.find_or_initialize_by(email: attrs[:email])
  user.name = attrs[:name]
  user.role = attrs[:role]

  # Keep seed idempotent: only set password on create or explicit reset request.
  if user.new_record? || ENV["SEED_FORCE_PASSWORD_RESET"] == "1"
    user.password = default_password
    user.password_confirmation = default_password
  end

  user.save!
end

admin = User.find_by!(email: "admin@local.test")
agent = User.find_by!(email: "agent@local.test")
customer = User.find_by!(email: "customer@local.test")

ticket_samples = [
  {
    title: "Checkout falhando no cartao",
    description: "Ao finalizar pagamento, o sistema retorna erro 500 no checkout.",
    priority: :urgent,
    status: :open,
    agent: nil
  },
  {
    title: "Nao recebi email de confirmacao",
    description: "Fiz cadastro com email valido, mas a confirmacao nao chegou.",
    priority: :medium,
    status: :in_progress,
    agent: agent
  },
  {
    title: "Erro ao atualizar dados cadastrais",
    description: "A tela salva, mas os dados antigos continuam aparecendo.",
    priority: :high,
    status: :resolved,
    agent: admin
  }
]

ticket_samples.each do |attrs|
  ticket = Ticket.find_or_initialize_by(title: attrs[:title], customer_id: customer.id)
  ticket.description = attrs[:description]
  ticket.priority = attrs[:priority]
  ticket.agent = attrs[:agent]
  ticket.save!

  next if ticket.status == attrs[:status].to_s

  # Advance status through valid transitions to respect model rules.
  transitions = {
    "open" => %w[in_progress],
    "in_progress" => %w[waiting_customer resolved],
    "waiting_customer" => %w[in_progress],
    "resolved" => %w[closed in_progress],
    "closed" => []
  }

  while ticket.status != attrs[:status].to_s
    next_status = transitions.fetch(ticket.status).find do |candidate|
      target = attrs[:status].to_s
      candidate == target || transitions.fetch(candidate, []).include?(target)
    end

    next_status ||= transitions.fetch(ticket.status).first
    break unless next_status

    ticket.update!(status: next_status)
  end
end

public_comment = Comment.find_or_initialize_by(
  ticket: Ticket.find_by!(title: "Nao recebi email de confirmacao", customer_id: customer.id),
  author: agent,
  body: "Estamos verificando o provedor de emails. Retornaremos em breve."
)
public_comment.internal = false
public_comment.save!

internal_note = Comment.find_or_initialize_by(
  ticket: Ticket.find_by!(title: "Erro ao atualizar dados cadastrais", customer_id: customer.id),
  author: admin,
  body: "Reproduzido em homologacao. Possivel problema de cache de sessao."
)
internal_note.internal = true
internal_note.save!

puts "Seeded users: #{User.where(email: seed_users.map { |u| u[:email] }).count}/#{seed_users.size}"
puts "Seeded tickets: #{Ticket.where(customer_id: customer.id).count}"
puts "Seeded comments: #{Comment.where(ticket_id: Ticket.where(customer_id: customer.id).select(:id)).count}"
