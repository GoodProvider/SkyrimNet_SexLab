VERSION=0.37.13
NAME=SkyrimNet SexLab

RELEASE_FILE=versions/SkyrimNet_SexLab ${VERSION}.7z

ANIM_SRC= C:\Skyrim\dev\overwrite\SKSE\Plugins\SkyrimNet_SexLab\animations\_local_
ANIM_DST= SKSE\Plugins\SkyrimNet_SexLab\animations\GoodProvider

merge:
	uv run ./python_scripts/merge_animations.py -s ${ANIM_SRC} -d ${ANIM_DST}
	git add ${ANIM_DST}/*
	git commit ${ANIM_DST}

update: 
	updateSpriggit.bat 
	serialize.bat 

# Rebuild main ESP from Spriggit/ (source of truth). Handlers are not Spriggit-backed yet.
esp:
	if not exist "SpriggitCLI\Spriggit.CLI.exe" call updateSpriggit.bat
	SpriggitCLI\Spriggit.CLI.exe convert-to-plugin -i "Spriggit\SkyrimNet_SexLab" -o "SkyrimNet_SexLab.esp"

dd: 
	cd headers
	git clone https://github.com/IHateMyKite/PapyrusSourcesDD
	python3 ./python_scripts/FOMOD-info.py -v ${VERSION} -n '${NAME}' -o FOMOD/info.xml FOMOD-source/info.xml

# Fails when a pex came from papyrus.exe (literal \" breaks Papyrus-built JSON). Rebuild with compile: pyro.
check-pex:
	python3 ./python_scripts/check_pex_escapes.py Scripts
	python3 ./python_scripts/check_pex_escapes.py patch_sexlab166/Scripts
	python3 ./python_scripts/corpse-patch-hashes.py --check
	python3 ./python_scripts/check_handler_vmad.py SkyrimNet_SexLab_Handler_UDNG.esp SkyrimNet_SexLab_Handler_DOM.esp

# SexLab 1.66 corpse patch: compile, then refresh CorpsePatchHashes.h (a pex embeds its compile time). Rebuild the DLL after.
corpse-patch:
	C:/Skyrim/tools/Pyro/pyro.exe skyrimse-sexlab166.ppj --game-path "C:\Skyrim\dev\skyrim"
	python3 ./python_scripts/corpse-patch-hashes.py

release: check-pex
	python3 ./python_scripts/info.py -v ${VERSION} -n '${NAME}' -o SKSE/Plugins/SkyrimNet_SexLab/info.json
	python3 ./python_scripts/fomod-update-name-version.py -v ${VERSION} -n '${NAME}' -o FOMOD/info.xml FOMOD_source/info.xml
	python3 ./python_scripts/fomod-update-name-version.py -v ${VERSION} -n '${NAME}' -o FOMOD/ModuleConfig.xml FOMOD_source/ModuleConfig.xml
	$(MAKE) esp
	if exist '${RELEASE_FILE}' rm /Q /S '${RELEASE_FILE}'

	if exist "$(subst /,\\,core)" rmdir /s /q "$(subst /,\\,core)"	
	mkdir core 
	powershell -NoProfile -Command "Copy-Item -Path 'Scripts','SKSE','SkyrimNet_SexLab.esp','PrismaUI' -Destination 'core/.' -Recurse -Force"
	@rem sex-graph.json (developer AnimEngine settings, Sex Graph panel) never ships.
	powershell -NoProfile -Command "$$p='core/SKSE/Plugins/SkyrimNet_SexLab/sex-graph.json'; if (Test-Path $$p) { Remove-Item -Force $$p }; exit 0"

	if exist "$(subst /,\\,handler_udng)" rmdir /s /q "$(subst /,\\,handler_udng)"	
	mkdir handler_udng 
	powershell -NoProfile -Command "Copy-Item -Path 'SkyrimNet_SexLab_Handler_UDNG.esp' -Destination 'handler_udng/.' -Recurse -Force"
	powershell -NoProfile -Command "foreach ($$f in 'webui/TargetMenu/Actor/options/0600_sexlab_bondage.json','webui/TargetMenu/Scene/options/0600_sexlab_bondage.json','bondage/group-devices.json') { $$d = Split-Path (Join-Path 'handler_udng/SKSE/Plugins/SkyrimNet_SexLab' $$f); New-Item -ItemType Directory -Force $$d | Out-Null; Copy-Item (Join-Path 'SKSE/Plugins/SkyrimNet_SexLab' $$f) $$d -Force }"

	if exist "$(subst /,\\,handler_dom)" rmdir /s /q "$(subst /,\\,handler_dom)"	
	mkdir handler_dom 
	powershell -NoProfile -Command "Copy-Item -Path 'SkyrimNet_SexLab_Handler_DOM.esp' -Destination 'handler_dom/.' -Recurse -Force"

	7z -bb1 a '${RELEASE_FILE}' -aoa FOMOD \
		core \
		images \
		handler_udng \
		handler_dom \
		patch_sexlab166/Scripts \
		option_virgin_blood \
		option_minigame

	if exist "$(subst /,\\,core)" rmdir /s /q "$(subst /,\\,core)"		
	if exist "$(subst /,\\,handler_udng)" rmdir /s /q "$(subst /,\\,handler_udng)"	
	if exist "$(subst /,\\,handler_dom)" rmdir /s /q "$(subst /,\\,handler_dom)"	

group_tags:
	python3 ./python_scripts/group-tags.py animations > SkyrimNet_SexLab/group_tags.json
