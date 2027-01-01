# Referência: domains/database/SKILL.md — Seção ORM
# Quando usar: identificação e correção de N+1 queries em ORMs
# Estilo SQLAlchemy 2.x: select() + Session.scalars(); o objeto Query
# (inclusive Model.query) é API legada desde o 2.0.
from sqlalchemy import select
from sqlalchemy.orm import joinedload, raiseload, selectinload

# =============================================================
# N+1 QUERY — problema
# =============================================================
# Dispara 1 query para buscar todos os users +
# 1 query adicional por user para carregar orders
users = session.scalars(select(User)).all()
for user in users:
    print(user.orders)  # query disparada a cada iteração

# =============================================================
# EAGER LOADING — coleções com selectinload
# =============================================================
# 2 queries no total: users e, depois, orders com WHERE user_id IN (...)
# É a estratégia recomendada para coleções (one-to-many, many-to-many)
stmt = select(User).options(selectinload(User.orders))
users = session.scalars(stmt).all()

# =============================================================
# EAGER LOADING — many-to-one com joinedload
# =============================================================
# 1 query com JOIN; adequado para o lado "muitos para um"
stmt = select(Order).options(joinedload(Order.user))
orders = session.scalars(stmt).all()
# Com joinedload em coleção, o resultado exige .unique():
# session.scalars(select(User).options(joinedload(User.orders))).unique().all()

# =============================================================
# BLOQUEAR LAZY LOAD ACIDENTAL
# =============================================================
# Por query: acessar user.orders sem carregar antes lança erro
stmt = select(User).options(raiseload(User.orders))
# No mapeamento, como padrão do relacionamento:
# orders: Mapped[list["Order"]] = relationship(lazy="raise")

# =============================================================
# NOTAS
# =============================================================
# - Lazy loading é conveniente em desenvolvimento, perigoso em produção
# - Ative logging de queries do ORM para verificar o SQL gerado
#   antes de ir a produção em pontos críticos de performance
# - Adicione índices explicitamente nas migrations — o ORM cria a
#   tabela mas raramente cria os índices que a aplicação precisa
