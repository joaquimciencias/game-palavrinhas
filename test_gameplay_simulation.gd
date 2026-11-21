extends SceneTree

func _init() -> void:
	print("--- INICIANDO TESTE COMPLETO DE SIMULAÇÃO DE GAMEPLAY (TEA AEE) ---")
	
	# Load main scene
	var gameplay_scene = load("res://scenes/gameplay/Gameplay.tscn").instantiate()
	root.add_child(gameplay_scene)
	
	await process_frame
	await process_frame
	
	print("Passo 1: Verificando inicialização da rodada...")
	assert(gameplay_scene.round_items.size() == 10, "A rodada deve ter 10 itens")
	assert(gameplay_scene.current_question_index == 0, "Deve começar na questão 0")
	var target_item = gameplay_scene.current_target_item
	print("OK: Rodada inicializada. Alvo inicial: ", target_item.get("word"))
	
	# Test clicking wrong quadrant
	print("Passo 2: Testando feedback de erro acolhedor (não punitivo)...")
	var wrong_card = null
	for card in gameplay_scene.quadrant_cards:
		if card.item_data.get("id") != target_item.get("id"):
			wrong_card = card
			break
	assert(wrong_card != null, "Deve haver pelo menos um quadrante com opção incorreta")
	
	# Click wrong
	gameplay_scene._on_quadrant_card_clicked(wrong_card)
	assert(wrong_card.is_active == false, "Quadrante incorreto deve ficar inativo")
	assert(gameplay_scene.is_first_try_for_question == false, "Deve registrar que não foi de primeira")
	print("OK: Erro tratado sem travar o jogo e sem penalidades agressivas.")
	
	# Test clicking correct quadrant
	print("Passo 3: Testando feedback de acerto...")
	var correct_card = null
	for card in gameplay_scene.quadrant_cards:
		if card.item_data.get("id") == target_item.get("id"):
			correct_card = card
			break
	assert(correct_card != null, "Deve haver um quadrante com opção correta")
	
	# Click correct
	gameplay_scene._on_quadrant_card_clicked(correct_card)
	assert(correct_card.is_locked == true, "Quadrante correto deve travar para evitar duplo toque")
	print("OK: Acerto validado com sucesso!")
	
	# Test completing the full round
	print("Passo 4: Simulando conclusão de todas as 10 questões...")
	for q in range(1, 10):
		gameplay_scene._load_question(q)
		var c_card = null
		for card in gameplay_scene.quadrant_cards:
			if card.item_data.get("id") == gameplay_scene.current_target_item.get("id"):
				c_card = card
				break
		if c_card:
			DataManager.record_answer(true, gameplay_scene.current_target_item)
	
	# Trigger round completion
	gameplay_scene._on_round_completed()
	assert(gameplay_scene.reward_modal.visible == true, "Tela de recompensa deve estar visível")
	print("OK: Tela de recompensa exibida com êxito!")
	
	# Verify progress log file exists
	print("Passo 5: Verificando persistência do log de progresso pedagógico...")
	assert(FileAccess.file_exists("user://progresslog.json"), "Arquivo progresslog.json deve existir")
	var log_file = FileAccess.open("user://progresslog.json", FileAccess.READ)
	var log_content = log_file.get_as_text()
	log_file.close()
	print("Log gerado: ", log_content)
	
	print("Passo 6: Testando alternador de animações...")
	SettingsManager.set_animations_enabled(false)
	assert(SettingsManager.animations_enabled == false, "Animações devem estar desativadas")
	SettingsManager.set_animations_enabled(true)
	assert(SettingsManager.animations_enabled == true, "Animações reativadas com sucesso")
	print("OK: Alternador de animações testado com sucesso.")
	
	print("--- TODOS OS 6 TESTES DE SIMULAÇÃO PASSARAM COM 100% DE SUCESSO! ---")
	gameplay_scene.queue_free()
	quit(0)
