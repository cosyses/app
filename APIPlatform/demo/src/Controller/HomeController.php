<?php

namespace App\Controller;

use App\Entity\Note;
use App\Repository\NoteRepository;
use Composer\InstalledVersions;
use Doctrine\DBAL\Platforms\PostgreSQLPlatform;
use Doctrine\ORM\EntityManagerInterface;
use Symfony\Bundle\FrameworkBundle\Controller\AbstractController;
use Symfony\Component\HttpFoundation\Request;
use Symfony\Component\HttpFoundation\Response;
use Symfony\Component\Routing\Attribute\Route;
use Symfony\Component\Validator\Validator\ValidatorInterface;

/**
 * A page for the notes of the API.
 */
class HomeController extends AbstractController
{
    public function __construct(
        private readonly EntityManagerInterface $entityManager,
        private readonly NoteRepository $notes,
    ) {
    }

    #[Route('/', name: 'home', methods: ['GET'])]
    public function index(): Response
    {
        $platform = $this->entityManager->getConnection()->getDatabasePlatform();

        return $this->render('home.html.twig', [
            'version' => ltrim((string) InstalledVersions::getPrettyVersion(InstalledVersions::isInstalled('api-platform/core') ? 'api-platform/core' : 'api-platform/symfony'), 'v'),
            'symfony' => \Symfony\Component\HttpKernel\Kernel::VERSION,
            'php' => \PHP_VERSION,
            'database' => $platform instanceof PostgreSQLPlatform ? 'PostgreSQL' : 'SQLite',
            'notes' => $this->notes->latest(),
        ]);
    }

    #[Route('/notes', name: 'note_add', methods: ['POST'])]
    public function add(Request $request, ValidatorInterface $validator): Response
    {
        if (!$this->isCsrfTokenValid('note', $request->getPayload()->getString('_token'))) {
            return new Response('Invalid token', Response::HTTP_FORBIDDEN, ['Content-Type' => 'text/plain']);
        }

        $note = new Note(trim($request->getPayload()->getString('text')));
        if (count($validator->validate($note)) > 0) {
            return new Response('A note has 1 to 200 characters', Response::HTTP_UNPROCESSABLE_ENTITY, ['Content-Type' => 'text/plain']);
        }
        $this->entityManager->persist($note);
        $this->entityManager->flush();

        return $this->redirect('/', Response::HTTP_SEE_OTHER);
    }
}
