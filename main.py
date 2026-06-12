import pygame

pygame.init()
screen = pygame.display.set_mode((1240,700))
clock = pygame.time.Clock()
running = True

player = pygame.Rect(620,350, 50,50)



while running:
    for event in pygame.event.get():
        if event.type == pygame.QUIT:
            running = False
    
    keys = pygame.key.get_pressed()

    if keys[pygame.K_ESCAPE]:
        running = False
    if keys[pygame.K_UP] or keys[pygame.K_w]:
        player = player.move(0,-10)
    if keys[pygame.K_DOWN] or keys[pygame.K_s]:
        player = player.move(0,10)
    if keys[pygame.K_LEFT] or keys[pygame.K_a]:
        player = player.move(-10,0)
    if keys[pygame.K_RIGHT] or keys[pygame.K_d]:
        player = player.move(10,0)

    screen.fill((0,0,0))

    pygame.draw.rect(screen, (255,255,255),player)

    pygame.display.flip()   

    clock.tick(60)    